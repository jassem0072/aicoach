import json, requests

KEY = open('.env').read().split('GEMINI_API_KEY=')[1].split('\n')[0].strip()

schema = {
    "type": "OBJECT",
    "properties": {
        "tacticalSummary": {
            "type": "OBJECT",
            "properties": {
                "formation": {"type": "STRING"},
                "style": {"type": "STRING", "enum": ["Attacking","Defensive","Balanced","Counter-Attacking"]},
                "attackRating": {"type": "INTEGER"},
                "possessionRating": {"type": "INTEGER"},
                "pressingRating": {"type": "INTEGER"},
                "summary": {"type": "STRING"},
            },
            "required": ["formation","style","attackRating","possessionRating","pressingRating","summary"],
        },
        "drillRecommendations": {
            "type": "ARRAY",
            "items": {
                "type": "OBJECT",
                "properties": {
                    "title": {"type": "STRING"}, "description": {"type": "STRING"},
                    "icon": {"type": "STRING"}, "duration": {"type": "STRING"},
                    "difficulty": {"type": "STRING", "enum": ["LOW","MEDIUM","HIGH"]},
                },
                "required": ["title","description","icon","duration","difficulty"],
            },
        },
        "roleExercises": {
            "type": "ARRAY",
            "items": {
                "type": "OBJECT",
                "properties": {
                    "role": {"type": "STRING"},
                    "exercise": {
                        "type": "OBJECT",
                        "properties": {
                            "title": {"type": "STRING"}, "focus": {"type": "STRING"},
                            "description": {"type": "STRING"}, "duration": {"type": "STRING"},
                            "difficulty": {"type": "STRING", "enum": ["LOW","MEDIUM","HIGH"]},
                        },
                        "required": ["title","focus","description","duration","difficulty"],
                    },
                },
                    "required": ["role","exercise"],
            },
        },
        "trainingSchedule": {
            "type": "ARRAY",
            "items": {
                "type": "OBJECT",
                "properties": {
                    "day": {"type": "STRING"}, "session": {"type": "STRING"},
                    "time": {"type": "STRING"}, "isActive": {"type": "BOOLEAN"},
                },
                "required": ["day","session","time","isActive"],
            },
        },
    },
    "required": ["tacticalSummary","drillRecommendations","trainingSchedule","roleExercises"],
}

prompt = """You are a football coaching AI. Analyze the following match data and return structured coaching insights.

MATCH DATA:
- Team 1 Ball Control: 16.2%
- Team 2 Ball Control: 83.8%

INSTRUCTIONS:
1. Formation: Identify the most likely formation.
2. Style: Classify as Attacking, Defensive, Balanced, or Counter-Attacking.
3. Ratings (0-100): attackRating, possessionRating, pressingRating.
4. Summary: 2-3 sentences.
5. Drill Recommendations: Generate 3 drills targeting the weakest areas.
6. Role Exercises: generate one exercise recommendation for each role slot in 4-3-3.

RULES:
- Base all on the provided data.
- For icon names, use standard Flutter/Material icon names.
"""

body = {
    "contents": [{"role":"user","parts":[{"text":prompt}]}],
    "generationConfig": {"responseMimeType":"application/json","responseSchema":schema},
}
r = requests.post(f"https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key={KEY}", json=body, timeout=90)
print("STATUS", r.status_code)
if r.status_code == 200:
    txt = r.json()["candidates"][0]["content"]["parts"][0]["text"]
    try:
        d = json.loads(txt)
        ts = d.get("tacticalSummary", {})
        print("formation:", ts.get("formation"), "style:", ts.get("style"))
        print("drills:", len(d.get("drillRecommendations") or []))
        print("roleEx:", len(d.get("roleExercises") or []))
        print("first drill:", json.dumps((d.get("drillRecommendations") or [{}])[0])[:200])
        print("first roleEx:", json.dumps((d.get("roleExercises") or [{}])[0])[:200])
        if not d.get("drillRecommendations"):
            print("RAW TAIL:", txt[-500:])
    except Exception as e:
        print("parse fail:", e)
        print("TEXT:", txt[:800])
else:
    print(r.text[:600])
