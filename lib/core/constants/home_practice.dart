/// Child-friendly wording for goals that are practised away from the screen
/// with a grown-up. The therapist's own goal text is never read to the child.
class HomePractice {
  const HomePractice(this.titleEn, this.titleUr, this.promptEn, this.promptUr, this.tipEn, this.tipUr, {this.kind = 'practise'});
  final String titleEn, titleUr, promptEn, promptUr, tipEn, tipUr;

  /// 'practise' (do it together), 'camera' (use the phone as a mirror).
  final String kind;
}

const homePractice = <String, HomePractice>{
  'g_06_02': HomePractice('Funny faces', 'مزے کے چہرے', 'Look in the mirror. Can you make a happy face?', 'آئینے میں دیکھیں۔ کیا آپ خوش چہرہ بنا سکتے ہیں؟', 'Make the face first so your child can copy you. Try happy, surprised and calm.', 'پہلے خود چہرہ بنائیں تاکہ بچہ نقل کر سکے۔ خوش، حیران اور پرسکون چہرہ آزمائیں۔', kind: 'camera'),
  'g_06_03': HomePractice('How do I feel?', 'میں کیسا محسوس کر رہا ہوں؟', 'How do you feel right now? Tell or show your grown-up.', 'آپ ابھی کیسا محسوس کر رہے ہیں؟ اپنے بڑے کو بتائیں یا دکھائیں۔', 'Offer two choices, such as “happy or tired?”. Pointing or a gesture counts as an answer.', 'دو انتخاب دیں، جیسے ”خوش یا تھکے ہوئے؟“۔ اشارہ بھی جواب ہے۔'),
  'g_10_01': HomePractice('Bathroom steps', 'باتھ روم کے قدم', 'Let’s go through the bathroom steps, one by one.', 'آئیں باتھ روم کے قدم ایک ایک کر کے دیکھیں۔', 'Name each step in the same order every time: door, sit, wipe, flush, wash hands.', 'ہر بار ایک ہی ترتیب سے بتائیں: دروازہ، بیٹھنا، صفائی، فلش، ہاتھ دھونا۔'),
  'g_10_02': HomePractice('Flush and wash', 'فلش اور ہاتھ دھونا', 'Flush, then wash your hands with soap.', 'فلش کریں، پھر صابن سے ہاتھ دھوئیں۔', 'If the flush is too loud, let your child stand at the door first.', 'اگر فلش کی آواز تیز لگے تو پہلے بچے کو دروازے پر کھڑا رہنے دیں۔'),
  'g_11_01': HomePractice('Use my spoon', 'میرا چمچ', 'Scoop slowly. Bring the spoon to your mouth.', 'آہستہ سے چمچ بھریں اور منہ تک لائیں۔', 'Start with thick food such as yoghurt. Guide the elbow, not the hand.', 'دہی جیسے گاڑھے کھانے سے شروع کریں۔ ہاتھ کے بجائے کہنی کو سہارا دیں۔'),
  'g_11_02': HomePractice('Drink from my cup', 'میرا کپ', 'Hold the cup with two hands. Take a small sip.', 'کپ دونوں ہاتھوں سے پکڑیں۔ ایک چھوٹا گھونٹ لیں۔', 'Fill the cup only a little so a spill is not a problem.', 'کپ تھوڑا سا بھریں تاکہ گرنے سے مسئلہ نہ ہو۔'),
  'g_12_01': HomePractice('Pinch and pick', 'انگلیوں سے اٹھائیں', 'Pick up the small things with your thumb and finger.', 'انگوٹھے اور انگلی سے چھوٹی چیزیں اٹھائیں۔', 'Use chickpeas or buttons and stay close, because small things can be swallowed.', 'چنے یا بٹن استعمال کریں اور پاس رہیں، چھوٹی چیزیں نگلی جا سکتی ہیں۔'),
  'g_12_02': HomePractice('Follow the line', 'لکیر پر چلیں', 'Draw along the line, nice and slow.', 'لکیر کے ساتھ آہستہ آہستہ چلائیں۔', 'Draw a thick curved line on paper and let your child trace it with a finger, then a crayon.', 'کاغذ پر موٹی گول لکیر بنائیں۔ بچہ پہلے انگلی، پھر رنگ سے اس پر چلے۔'),
  'g_13_01': HomePractice('Airplane arms', 'جہاز کے پر', 'Stand up and stretch your arms like an airplane!', 'کھڑے ہوں اور جہاز کی طرح بازو پھیلائیں!', 'Stand beside your child and do it together. Count to five, then rest.', 'بچے کے ساتھ کھڑے ہو کر خود بھی کریں۔ پانچ تک گنیں، پھر آرام کریں۔'),
  'g_13_02': HomePractice('Tap the beat', 'تال بجائیں', 'Tap, tap, stop. Copy the beat!', 'تھپ، تھپ، رکیں۔ تال کی نقل کریں!', 'Tap on the table with your hand. Begin with two slow taps.', 'میز پر ہاتھ سے تال بجائیں۔ دو آہستہ تھپکیوں سے شروع کریں۔'),
  'g_15_01': HomePractice('Time to change', 'اب کچھ اور', 'Five, four, three, two, one. All done! What is next?', 'پانچ، چار، تین، دو، ایک۔ ختم! اب کیا کریں گے؟', 'Give the same warning before every change, and show what comes next.', 'ہر تبدیلی سے پہلے ایک ہی طرح بتائیں اور دکھائیں کہ آگے کیا ہے۔'),
  'g_15_02': HomePractice('Plan B is okay', 'دوسرا انتخاب بھی ٹھیک ہے', 'We don’t have that today. Which one would you like instead?', 'وہ آج نہیں ہے۔ اس کی جگہ کون سا چاہیے؟', 'Show two other choices. Praise the choosing, even if your child is a little upset.', 'دو اور چیزیں دکھائیں۔ بچہ تھوڑا ناراض ہو تب بھی انتخاب پر شاباش دیں۔'),
  'g_19_01': HomePractice('Try again gently', 'آہستہ سے دوبارہ', 'Oops! Take a breath, then try once more.', 'کوئی بات نہیں! سانس لیں، پھر دوبارہ کریں۔', 'Show it with your own small mistake: pause, breathe, try again.', 'اپنی چھوٹی غلطی سے دکھائیں: رکیں، سانس لیں، دوبارہ کریں۔'),
  'g_21_01': HomePractice('My morning', 'میری صبح', 'Good morning! What do we do first?', 'صبح بخیر! ہم پہلے کیا کرتے ہیں؟', 'Go through the steps in order: bathroom, teeth, clothes, breakfast.', 'ترتیب سے کریں: باتھ روم، دانت، کپڑے، ناشتہ۔'),
  'g_22_01': HomePractice('Danger signs', 'خطرے کے نشان', 'Find the danger sign. We do not touch!', 'خطرے کا نشان ڈھونڈیں۔ ہم اسے نہیں چھوتے!', 'Walk around the home and point out sockets, the stove and medicines.', 'گھر میں گھوم کر ساکٹ، چولہا اور دوائیاں دکھائیں۔'),
  'g_22_02': HomePractice('Stop and freeze', 'رکیں!', 'Walk, walk, walk… and stop!', 'چلیں، چلیں، چلیں… اور رکیں!', 'Play it as a game indoors first, using a calm voice. Praise every stop.', 'پہلے گھر کے اندر پرسکون آواز میں کھیل کی طرح کریں۔ ہر بار رکنے پر شاباش دیں۔'),
  'mt_049': HomePractice('Drink from my cup', 'میرا کپ', 'Hold the cup with two hands. Take a small sip.', 'کپ دونوں ہاتھوں سے پکڑیں۔ ایک چھوٹا گھونٹ لیں۔', 'Fill the cup only a little so a spill is not a problem.', 'کپ تھوڑا سا بھریں تاکہ گرنے سے مسئلہ نہ ہو۔'),
  'mt_050': HomePractice('Fork and spoon', 'کانٹا اور چمچ', 'Let’s eat with our fork and spoon.', 'آئیں کانٹے اور چمچ سے کھائیں۔', 'Begin with one easy food and help only when needed.', 'ایک آسان کھانے سے شروع کریں اور صرف ضرورت پر مدد کریں۔'),
  'mt_056': HomePractice('Bathroom time', 'باتھ روم کا وقت', 'It is bathroom time. Let’s go together.', 'باتھ روم کا وقت ہے۔ آئیں ساتھ چلیں۔', 'Go at the same times each day. Stay calm about accidents.', 'روز ایک ہی وقت پر جائیں۔ حادثہ ہو جائے تو پرسکون رہیں۔'),
};
