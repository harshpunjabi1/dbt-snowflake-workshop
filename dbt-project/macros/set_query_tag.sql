{#
    Overrides dbt-snowflake's set_query_tag so every query dbt runs for a model
    is tagged with that model's name. Snowflake's QUERY_ATTRIBUTION_HISTORY
    keeps the tag, so cost per dbt model is one GROUP BY away (Lab 7).
    Pattern from dbt's Snowflake configuration docs.
#}
{% macro set_query_tag() -%}
    {% set new_query_tag = 'dbt:' ~ model.name %}
    {% if new_query_tag %}
        {% set original_query_tag = get_current_query_tag() %}
        {{ log("Setting query_tag to '" ~ new_query_tag ~ "'. Will reset to '" ~ original_query_tag ~ "' after materialization.") }}
        {% do run_query("alter session set query_tag = '{}'".format(new_query_tag)) %}
        {{ return(original_query_tag) }}
    {% endif %}
    {{ return(none) }}
{%- endmacro %}
