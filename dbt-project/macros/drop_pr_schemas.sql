{#
    Drops every schema this pull request created: pr_<n> and pr_<n>_<custom>.
    Called by .github/workflows/dbt-pr-cleanup.yml when a pull request closes.
#}
{% macro drop_pr_schemas() %}
    {% if target.name != 'ci' %}
        {{ exceptions.raise_compiler_error("drop_pr_schemas only runs against the ci target") }}
    {% endif %}

    {% set find_schemas %}
        select schema_name
        from {{ target.database }}.information_schema.schemata
        where lower(schema_name) = lower('{{ target.schema }}')
            or startswith(lower(schema_name), lower('{{ target.schema }}_'))
    {% endset %}

    {% for schema_name in run_query(find_schemas).columns[0].values() %}
        {% do log('Dropping ' ~ target.database ~ '.' ~ schema_name, info=true) %}
        {% do run_query('drop schema if exists ' ~ target.database ~ '.' ~ schema_name ~ ' cascade') %}
    {% endfor %}
{% endmacro %}
