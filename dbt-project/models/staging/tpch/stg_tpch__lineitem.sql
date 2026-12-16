with

source as (

    select * from {{ source('tpch', 'lineitem') }}

),

renamed as (

    select
        l_orderkey as order_id,
        l_linenumber as line_number,
        l_partkey as part_id,
        l_suppkey as supplier_id,
        l_returnflag as return_flag,
        l_linestatus as line_status,
        l_shipmode as ship_mode,
        l_shipdate as shipped_date,
        l_commitdate as committed_date,
        l_receiptdate as received_date,
        l_quantity as quantity,
        cast(l_extendedprice as number(12, 2)) as gross_amount_usd,
        l_discount as discount_rate,
        l_tax as tax_rate

    from source

)

select * from renamed
