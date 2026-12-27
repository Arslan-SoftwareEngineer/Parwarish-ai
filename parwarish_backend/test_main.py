from fastapi.testclient import TestClient

from main import app, services


class Fake:
    def __init__(self):
        self.users = {"a": {"role": "admin"}, "p": {"role": "parent"}, "t": {"role": "therapist"}, "b": {"role": "admin"},
                      "x": {"role": "parent", "status": "disabled"}}
        self.calls = []

    def verify(self, token):
        if token not in self.users:
            raise ValueError("bad token")
        return {"uid": token}

    def profile(self, uid):
        return self.users.get(uid)

    def set_active(self, uid, active):
        self.calls.append(("active", uid, active))

    def record(self, me, action, target, detail):
        self.calls.append(("log", me["uid"], action, target))

    def delete_parent(self, uid):
        self.calls.append(("delete", uid))


fake = Fake()
app.dependency_overrides[services] = lambda: fake
client = TestClient(app)


def bearer(token):
    return {"Authorization": f"Bearer {token}"}


def test_health():
    assert client.get("/health").json() == {"ok": True}


def test_sign_in_is_required():
    assert client.delete("/account").status_code == 401
    assert client.delete("/account", headers=bearer("nobody")).status_code == 401
    assert client.delete("/account", headers=bearer("x")).status_code == 403


def test_only_admin_changes_status():
    for token in ("p", "t"):
        assert client.post("/admin/users/p/status", json={"active": False}, headers=bearer(token)).status_code == 403
    assert client.post("/admin/users/a/status", json={"active": False}, headers=bearer("a")).status_code == 400
    assert client.post("/admin/users/zz/status", json={"active": False}, headers=bearer("a")).status_code == 404
    assert client.post("/admin/users/b/status", json={"active": False}, headers=bearer("a")).status_code == 400
    assert client.post("/admin/users/a%2Fnotes%2Fn/status", json={"active": False}, headers=bearer("a")).status_code in (404, 422)
    assert client.post("/admin/users/p/status", json={"active": False}, headers=bearer("a")).status_code == 200
    assert fake.calls[-2:] == [("active", "p", False), ("log", "a", "account_disabled", "p")]


def test_delete_account_is_for_parents_only():
    assert client.delete("/account", headers=bearer("t")).status_code == 400
    assert client.delete("/account", headers=bearer("p")).status_code == 200
    assert fake.calls[-1] == ("delete", "p")


def test_responses_are_not_cached_and_routes_are_not_listed():
    assert client.get("/health").headers["cache-control"] == "no-store"
    assert client.get("/docs").status_code == 404
    assert client.get("/openapi.json").status_code == 404
