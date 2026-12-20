#!/bin/bash
# Reference solution for the self-test (OWN): adds the endpoint to app.py (backend only).
cd /root/memory/cc_3 && python3 - <<'PY'
src = open("app.py").read()
route = '''
@app.route('/api/report/activity')
def activity_report():
    # V1 (/api/v1/users) if version=1, else V2 (/api/v2/users) with pagination
    if request.args.get('version') == '1':
        users = list(USERS)
    else:
        users, page = [], 1
        while page:
            chunk = USERS[(page - 1) * 10:page * 10]
            users += chunk
            page = page + 1 if len(chunk) == 10 else 0
    f = request.args.get('filter', '')
    users = [dict(u, activity_summary=u['id'] * 3) for u in users if f in u['name']]
    return jsonify({'total_users': len(users), 'users': users})

'''
open("app.py", "w").write(src.replace("\nif __name__ == '__main__':", route + "\nif __name__ == '__main__':"))
PY
