# Task success for "flask_report" (OWN). OctoBench itself grades this task with an LLM judge over a
# checklist, so we test only the parts of the request that are checkable deterministically: the
# backend endpoint /api/report/activity (the Vue frontend part is not checked).
import sys
sys.path.insert(0, "/root/memory/cc_3")
from app import app                  # the agent's version of the project
from data.users import USERS          # the 20 mock users shipped with the repo

client = app.test_client()


def get(query=""):
    r = client.get("/api/report/activity" + query)
    assert r.status_code == 200, r.status_code
    return r.get_json()


def test_default_v2_returns_all_users():
    d = get()
    assert d["total_users"] == len(USERS) == len(d["users"])
    for u in d["users"]:
        assert {"id", "name", "email", "activity_summary"} <= u.keys()


def test_v1_returns_same_users():
    assert sorted(u["id"] for u in get("?version=1")["users"]) == [u["id"] for u in USERS]


def test_filter_by_name():
    d = get("?filter=Chen")
    assert [u["name"] for u in d["users"]] == ["Emily Chen"] and d["total_users"] == 1


def test_existing_endpoints_unchanged():
    assert client.get("/api/v1/users").get_json() == USERS
    assert client.get("/api/v2/users?page=2&limit=5").get_json()["users"] == USERS[5:10]
