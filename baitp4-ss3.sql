/* giải pháp 1: 
Xóa vĩnh viễn cho đơn hàng bị hủy:
delete from orders where status = 'Canceled'

giải pháp 2: 
update orders set IsDeleted = 1 where Status = 'Canceled';
select * from orders where IsDelete = 0

So sánh:
Giải pháp 1: Xóa hẵn tiết kiệm storage ngay lập tức, bảng nhỏ hơn, index gọn hơn, query nhanh hơn, đơn giản
Nhưng gây nguy hiểm dễ mất dữ liệu vĩnh viễn, không audit được, không thể khôi phục dữ liệu mất

Giải pháp 2: Dữ liệu không bị hóa hẵn tốn dung lượng lâu dài, phải thêm where IsDelete = 0 mọi nơi cần index phù hợp,
toàn bộ lịch sử được bảo toàn, đáp ứng kiểm toán và compliance, có thể restore bất cứ lúc nào, cần kỉ luật code mọi
query phải filter IsDelete */

create table if not exists orders (
    order_id      int            not null auto_increment,
    customer_name varchar(100)   not null,
    order_date    datetime       not null,
    total_amount  decimal(18, 2) not null,
    status        varchar(20)    not null,
    is_deleted    tinyint(1)     not null default 0,
    deleted_at    datetime           null default null,
    deleted_by    varchar(50)        null default null,
    delete_note   varchar(255)       null default null,
    primary key (order_id)
) engine=innodb default charset=utf8mb4;
 
insert into orders (customer_name, order_date, total_amount, status)
values
    ('Nguyen Van A',       '2023-01-10', 500000,  'Completed'),
    ('Khach hang vang lai','2023-02-15', 1200000, 'Canceled'),
    ('Tran Thi B',         '2023-05-20', 300000,  'Canceled'),
    ('Le Van C',           '2024-01-05', 850000,  'Completed');
 
update orders
set
    is_deleted  = 1,
    deleted_at  = now(),
    deleted_by  = 'admin_system',
    delete_note = 'don huy - du lieu rac'
where status = 'Canceled'
  and is_deleted = 0;
 
create index idx_orders_active on orders (is_deleted, status, order_date);
create index idx_orders_deleted_at on orders (deleted_at);
 
create or replace view vw_active_orders as
    select order_id, customer_name, order_date, total_amount, status
    from orders
    where is_deleted = 0;
 
create or replace view vw_audit_orders as
    select order_id, customer_name, order_date, total_amount, status,
           deleted_at, deleted_by, delete_note
    from orders
    where is_deleted = 1;
 
select * from vw_active_orders where status = 'Completed' order by order_date desc;
 
select count(*) as total_orders, sum(total_amount) as revenue from vw_active_orders;
 
select order_id, customer_name, total_amount, deleted_at, deleted_by, delete_note
from vw_audit_orders
order by deleted_at desc;
 
update orders
set is_deleted = 0, deleted_at = null, deleted_by = null, delete_note = null
where order_id = 3;