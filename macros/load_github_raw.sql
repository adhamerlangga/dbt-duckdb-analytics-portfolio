{#
    Loads the GitHub Archive raw files (data/github_archive/*.json.gz) into
    raw_github.github_events so a fresh clone can run `dbt build` with no
    extra setup step. Runs once: skips if the table already exists.
#}
{% macro load_github_raw() %}
    {% if execute and target.type == 'duckdb' %}
        {% set sql %}
            create schema if not exists raw_github;
            create table if not exists raw_github.github_events as
            select *
            from read_json_auto(
                'data/github_archive/*.json.gz',
                ignore_errors = true
            );
        {% endset %}
        {% do run_query(sql) %}
    {% endif %}
{% endmacro %}
