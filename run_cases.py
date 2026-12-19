import json, datetime, requests

URL = "http://127.0.0.1:5001/todue-f3cf5/us-central1/parseTask"
CATS = ["Homework", "Chores", "Work", "Errands", "Personal", "Health", "General"]
today = datetime.date.today().isoformat()

for c in json.load(open("cases.json")):
    r = requests.post(URL, json={"data": {"text": c["input"], "categories": CATS, "today": today}})
    out = r.json().get("result", r.json())
    ok = out.get("category") == c["category"]
    print("PASS" if ok else "FAIL", c["input"], "->", out)
