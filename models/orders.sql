{% set payment_methods = ['credit_card', 'coupon', 'bank_transfer', 'gift_card'] %}

with orders as (

    select * from {{ ref('stg_orders') }}

),

payments as (

    select * from {{ ref('stg_payments') }}

),

order_payments as (

    select
        order_id,

        {% for payment_method in payment_methods -%}
        sum(case when payment_method = '{{ payment_method }}' then payment_amount else 0 end) as {{ payment_method }}_amount,
        {% endfor -%}

        sum(payment_amount) as total_amount

    from payments

    group by order_id

),

qualifying_payments as (

    select
        payments.order_id,
        coalesce(sum(payments.payment_amount), 0) as retained_revenue,
        count(*) as qualifying_payment_count

    from payments

    inner join orders
        on payments.order_id = orders.order_id

    where orders.status = 'completed'
      and payments.payment_method in ('credit_card', 'gift_card', 'bank_transfer')

    group by payments.order_id

),

final as (

    select
        orders.order_id,
        orders.customer_id,
        orders.order_date,
        orders.status,

        {% for payment_method in payment_methods -%}

        order_payments.{{ payment_method }}_amount,

        {% endfor -%}
        order_payments.total_amount as amount,
        coalesce(qualifying_payments.retained_revenue, 0) as retained_revenue,
        coalesce(qualifying_payments.qualifying_payment_count, 0) as qualifying_payment_count

    from orders

    left join order_payments
        on orders.order_id = order_payments.order_id

    left join qualifying_payments
        on orders.order_id = qualifying_payments.order_id

)

select * from final
