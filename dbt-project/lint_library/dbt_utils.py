"""Stand-in for dbt_utils so SQLFluff's offline jinja templater can render models.

SQLFluff exposes each module in library_path as a namespace, so
{{ dbt_utils.generate_surrogate_key([...]) }} renders without a Snowflake login.
dbt never loads this file; it uses the real dbt_utils package.
"""


def generate_surrogate_key(field_list):
    return "md5(concat(" + ", ".join(field_list) + "))"
