"""Generate per-student setup and teardown SQL from students.csv.

Usage:
    python generate_student_sql.py students.csv

Writes:
    02_create_students.sql   run as ACCOUNTADMIN after 01_admin_setup.sql
    99_teardown.sql          run as ACCOUNTADMIN after the workshop
    student_passwords.csv    temporary passwords to hand out; never commit it

The username slug (<USER>) is everything before the @ in the email,
lowercased, with any character other than a-z, 0-9 and _ replaced by _.
"""

import csv
import re
import secrets
import string
import sys
from pathlib import Path

HERE = Path(__file__).parent


def slug(email: str) -> str:
    return re.sub(r"[^a-z0-9_]", "_", email.split("@")[0].lower())


def temp_password() -> str:
    alphabet = string.ascii_letters + string.digits
    core = "".join(secrets.choice(alphabet) for _ in range(14))
    return f"Ql-{core}9a"


def main(csv_path: str) -> None:
    create_tpl = (HERE / "student_template.sql").read_text()
    teardown_tpl = (HERE / "teardown_template.sql").read_text()

    with open(csv_path, newline="") as f:
        emails = [row["email"].strip() for row in csv.DictReader(f) if row["email"].strip()]

    users = [slug(e) for e in emails]
    dupes = {u for u in users if users.count(u) > 1}
    if dupes:
        sys.exit(f"Duplicate username slugs: {sorted(dupes)}. Edit the emails and rerun.")

    create_parts = ["use role accountadmin;\n"]
    teardown_parts = ["use role accountadmin;\n"]
    passwords = [("email", "snowflake_user", "temporary_password")]

    for email, user in zip(emails, users):
        pw = temp_password()
        fill = {"{USER}": user, "{EMAIL}": email, "{TEMP_PASSWORD}": pw}
        block, tblock = create_tpl, teardown_tpl
        for key, value in fill.items():
            block = block.replace(key, value)
            tblock = tblock.replace(key, value)
        create_parts.append(block)
        teardown_parts.append(tblock)
        passwords.append((email, f"quicklabs_{user}", pw))

    (HERE / "02_create_students.sql").write_text("\n".join(create_parts))
    (HERE / "99_teardown.sql").write_text("\n".join(teardown_parts))
    with open(HERE / "student_passwords.csv", "w", newline="") as f:
        csv.writer(f).writerows(passwords)

    print(f"Generated setup for {len(users)} students: {', '.join(users)}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
