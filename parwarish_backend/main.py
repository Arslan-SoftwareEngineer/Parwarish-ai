"""Server-only account operations. Every route checks a Firebase ID token.

The app works without this service. It adds what a client may not do:
disabling sign-in itself and deleting an account.
"""
import os

from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel


class Firebase:
    def __init__(self):
        import firebase_admin
        from firebase_admin import auth, firestore

        if not firebase_admin._apps:
            firebase_admin.initialize_app()  # reads GOOGLE_APPLICATION_CREDENTIALS
        self.auth, self.db = auth, firestore.client()

    def verify(self, token):
        return self.auth.verify_id_token(token, check_revoked=True)

    def profile(self, uid):
        return self.db.document(f"users/{uid}").get().to_dict()

    def set_active(self, uid, active):
        self.auth.update_user(uid, disabled=not active)
        if not active:
            self.auth.revoke_refresh_tokens(uid)
        self.db.document(f"users/{uid}").set({"status": "active" if active else "disabled"}, merge=True)

    def delete_parent(self, uid):
        # Children stay with the centre; only the link to this parent is cleared.
        for child in self.db.collection("children").where("parentUid", "==", uid).stream():
            child.reference.update({"parentUid": ""})
        for note in self.db.collection(f"users/{uid}/notes").stream():
            note.reference.delete()
        self.db.document(f"users/{uid}").delete()
        self.auth.delete_user(uid)


_firebase = None


def services():
    global _firebase
    if _firebase is None:
        _firebase = Firebase()
    return _firebase


def current_user(authorization: str = Header(default=""), fb=Depends(services)):
    scheme, _, token = authorization.partition(" ")
    if scheme.lower() != "bearer" or not token:
        raise HTTPException(401, "Sign in required")
    try:
        uid = fb.verify(token)["uid"]
    except Exception:
        raise HTTPException(401, "Invalid or expired sign-in")
    profile = fb.profile(uid)
    if not profile or profile.get("status") == "disabled":
        raise HTTPException(403, "Account unavailable")
    return {"uid": uid, **profile}


def admin(user=Depends(current_user)):
    if user.get("role") != "admin":
        raise HTTPException(403, "Administrators only")
    return user


class Status(BaseModel):
    active: bool


app = FastAPI(title="Parwarish.ai admin service")
app.add_middleware(
    CORSMiddleware,
    allow_origins=[o for o in os.getenv("ALLOWED_ORIGINS", "").split(",") if o],
    allow_methods=["GET", "POST", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)


@app.get("/health")
def health():
    return {"ok": True}


@app.post("/admin/users/{uid}/status")
def set_status(uid: str, body: Status, me=Depends(admin), fb=Depends(services)):
    if uid == me["uid"]:
        raise HTTPException(400, "You cannot disable your own account")
    if not fb.profile(uid):
        raise HTTPException(404, "No such user")
    fb.set_active(uid, body.active)
    return {"ok": True}


@app.delete("/account")
def delete_account(me=Depends(current_user), fb=Depends(services)):
    if me.get("role") != "parent":
        raise HTTPException(400, "Ask an administrator to close a centre account")
    fb.delete_parent(me["uid"])
    return {"ok": True}
