-- Classic Cars / CSCI-UA.0060 期末 SQL 模板（SQLite）
-- 依据实际 cars.db、final_exam_prep.pdf 和 home 3/join_demo.sql 编写。
-- 本文件中的可执行语句全是 SELECT；增删改与参数占位示例放在注释块内，避免误改原库。
-- 可逐题复制并替换条件、表名、列名；不要在考试答案中提交整份文件。
-- 先看 Cars_表结构与关系.md：员工 → 客户 → 订单 → 明细 → 产品。

-- ============================================================
-- 00. 万能解题骨架与关键顺序
-- ============================================================
-- ① 题目要显示什么？确定 SELECT 列；若问“姓名”，不要只给 ID。
-- ② 哪张表存着目标数据？沿主键/外键写 JOIN ... ON ...。
-- ③ WHERE 先筛原始行；GROUP BY 指定统计单位；HAVING 再筛统计组。
-- ④ ORDER BY 排序；LIMIT 取前 N。聚合后只选分组列或聚合结果。
-- ⑤ 销售额 = orderdetails.quantityOrdered * orderdetails.priceEach。
--    多层 JOIN 会重复订单/客户；计数时看清 COUNT(*)、COUNT(列)、COUNT(DISTINCT 列)。
/*
SELECT 分组列, 聚合函数(明细列) AS 别名
FROM 主表 AS a
JOIN 关联表 AS b ON a.主键 = b.外键
WHERE 行级条件
GROUP BY 分组列
HAVING 聚合函数(明细列) > 阈值
ORDER BY 别名 DESC
LIMIT 10;
*/

-- ============================================================
-- 01. 基本 SELECT、筛选、去重、排序
-- ============================================================

-- 1.1 指定列、别名、WHERE；列出美国客户及信用额度。
SELECT c.customerId, c.customerName, c.creditLimit
FROM customer AS c
WHERE c.country = 'USA'
ORDER BY c.customerName;

-- 1.2 DISTINCT 去掉重复值；列出客户所在国家。
SELECT DISTINCT c.country
FROM customer AS c
ORDER BY c.country;

-- 1.3 LIKE：% 匹配任意长度，_ 匹配恰好一个字符。
SELECT p.productId, p.productName
FROM product AS p
WHERE p.productName LIKE '%Ford%'
ORDER BY p.productName;

-- 1.4 IN、BETWEEN、日期比较；本库日期为 YYYY-MM-DD，便于按字符串顺序比较。
SELECT o.orderId, o.orderDate, o.status
FROM orders AS o
WHERE o.status IN ('Shipped', 'Resolved')
  AND o.orderDate BETWEEN '2003-01-01' AND '2003-12-31'
ORDER BY o.orderDate, o.orderId;

-- 1.5 NULL 只能用 IS NULL / IS NOT NULL 判断，不能用 = NULL。
SELECT o.orderId, o.orderDate, o.status
FROM orders AS o
WHERE o.shippedDate IS NULL
ORDER BY o.orderDate;

-- 1.6 取价格最高的 5 种产品；并列时用第二排序键稳定结果。
SELECT p.productId, p.productName, p.MSRP
FROM product AS p
ORDER BY p.MSRP DESC, p.productId
LIMIT 5;

-- ============================================================
-- 02. INNER JOIN、LEFT JOIN、多表连接、自连接
-- ============================================================

-- 2.1 INNER JOIN 只保留两边均有匹配的行；显示订单与客户姓名。
SELECT o.orderId, o.orderDate, c.customerName
FROM orders AS o
JOIN customer AS c ON o.customerId = c.customerId
ORDER BY o.orderId
LIMIT 10;

-- 2.2 LEFT JOIN 保留左边全部客户，包括没有订单的客户。
-- COUNT(o.orderId) 在未匹配时是 0；COUNT(*) 会把空扩展行也算成 1。
SELECT c.customerId, c.customerName, COUNT(o.orderId) AS orderCount
FROM customer AS c
LEFT JOIN orders AS o ON o.customerId = c.customerId
GROUP BY c.customerId, c.customerName
ORDER BY orderCount DESC, c.customerId;

-- 2.3 反连接：找没有订单的客户。右表主键为 NULL 表示未匹配。
SELECT c.customerId, c.customerName
FROM customer AS c
LEFT JOIN orders AS o ON o.customerId = c.customerId
WHERE o.orderId IS NULL
ORDER BY c.customerName;

-- 2.4 四表 JOIN：客户 → 订单 → 明细 → 产品。
SELECT c.customerName, o.orderId, p.productName,
       od.quantityOrdered, od.priceEach,
       od.quantityOrdered * od.priceEach AS lineRevenue
FROM customer AS c
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
JOIN product AS p ON p.productId = od.productId
WHERE c.customerId = 103
ORDER BY o.orderId, od.orderLineNumber;

-- 2.5 五表 JOIN：员工 → 客户 → 订单 → 明细 → 产品。
-- 员工与客户的连接键名称不同，必须按原 schema 写完整 ON 条件。
SELECT e.employeeId, e.firstName, e.lastName,
       c.customerName, o.orderId, p.productName
FROM employee AS e
JOIN customer AS c ON c.salesRepEmployeeNumber = e.employeeId
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
JOIN product AS p ON p.productId = od.productId
ORDER BY e.employeeId, o.orderId
LIMIT 10;

-- 2.6 自连接：员工及其上级。reportsTo 在原 schema 中未声明 FK，但可按值关联。
SELECT e.employeeId, e.firstName || ' ' || e.lastName AS employeeName,
       m.firstName || ' ' || m.lastName AS managerName
FROM employee AS e
LEFT JOIN employee AS m ON e.reportsTo = m.employeeId
ORDER BY e.employeeId;

-- 注意：要保留 LEFT JOIN 左表中“无匹配”的行，不要随意把右表条件
-- 写进 WHERE；例如 WHERE o.status = 'Shipped' 会排除 o 为 NULL 的客户。

-- ============================================================
-- 03. 聚合、GROUP BY、HAVING、DISTINCT
-- ============================================================

-- 3.1 COUNT / MIN / MAX：按订单状态统计数量与日期范围。
SELECT o.status, COUNT(*) AS orderCount,
       MIN(o.orderDate) AS firstOrderDate,
       MAX(o.orderDate) AS lastOrderDate
FROM orders AS o
GROUP BY o.status
ORDER BY orderCount DESC;

-- 3.2 SUM / ROUND：每位客户的总销售额（只含有订单明细的客户）。
SELECT c.customerId, c.customerName,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS totalRevenue
FROM customer AS c
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
GROUP BY c.customerId, c.customerName
ORDER BY totalRevenue DESC;

-- 3.3 WHERE 筛明细行，HAVING 筛分组；找 2004 年销售额超过 100000 的客户。
SELECT c.customerId, c.customerName,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS revenue2004
FROM customer AS c
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
WHERE o.orderDate >= '2004-01-01' AND o.orderDate < '2005-01-01'
GROUP BY c.customerId, c.customerName
HAVING SUM(od.quantityOrdered * od.priceEach) > 100000
ORDER BY revenue2004 DESC;

-- 3.4 AVG：按产品系列求产品平均建议零售价。
SELECT p.productLine, COUNT(*) AS productCount,
       ROUND(AVG(p.MSRP), 2) AS averageMSRP
FROM product AS p
GROUP BY p.productLine
ORDER BY averageMSRP DESC;

-- 3.5 连到明细后，一笔订单会出现多次。若题目问订单数，用 DISTINCT。
SELECT c.customerId, c.customerName,
       COUNT(DISTINCT o.orderId) AS orderCount,
       COUNT(od.productId) AS lineCount
FROM customer AS c
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
GROUP BY c.customerId, c.customerName
ORDER BY orderCount DESC, c.customerId;

-- 3.6 订单总额：复合主键保证一笔订单的每个产品仅有一条明细。
SELECT o.orderId, c.customerName,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS orderTotal
FROM orders AS o
JOIN customer AS c ON c.customerId = o.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
GROUP BY o.orderId, c.customerName
ORDER BY orderTotal DESC
LIMIT 10;

-- ============================================================
-- 04. 子查询：标量、IN、EXISTS、相关子查询
-- ============================================================

-- 4.1 标量子查询只返回一个值；找高于全库平均 MSRP 的产品。
SELECT p.productId, p.productName, p.MSRP
FROM product AS p
WHERE p.MSRP > (SELECT AVG(p2.MSRP) FROM product AS p2)
ORDER BY p.MSRP DESC;

-- 4.2 IN 子查询返回一列多个值；找 2004 年有订单的客户。
SELECT c.customerId, c.customerName
FROM customer AS c
WHERE c.customerId IN (
    SELECT o.customerId
    FROM orders AS o
    WHERE o.orderDate >= '2004-01-01' AND o.orderDate < '2005-01-01'
)
ORDER BY c.customerName;

-- 4.3 EXISTS 只问是否存在匹配行；子查询引用外层 p.productId，故为相关子查询。
SELECT p.productId, p.productName
FROM product AS p
WHERE EXISTS (
    SELECT 1
    FROM orderdetails AS od
    WHERE od.productId = p.productId
)
ORDER BY p.productName;

-- 4.4 NOT EXISTS 找从未下单的客户；比 NOT IN 更不易受 NULL 影响。
SELECT c.customerId, c.customerName
FROM customer AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.customerId = c.customerId
)
ORDER BY c.customerName;

-- 4.5 相关标量子查询：找每个产品系列中 MSRP 最高的产品；保留并列。
SELECT p.productLine, p.productId, p.productName, p.MSRP
FROM product AS p
WHERE p.MSRP = (
    SELECT MAX(p2.MSRP)
    FROM product AS p2
    WHERE p2.productLine = p.productLine
)
ORDER BY p.productLine, p.productId;

-- ============================================================
-- 05. 期末讲义的组合题：从字段位置推导 JOIN 路径
-- ============================================================

-- 5.1 哪位员工总销售额最高？对应 home 3/join_demo.sql。
-- 销售额在 od，销售代表在 c；路径 e → c → o → od。
SELECT e.employeeId, e.firstName, e.lastName,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS totalRevenue
FROM employee AS e
JOIN customer AS c ON c.salesRepEmployeeNumber = e.employeeId
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
GROUP BY e.employeeId, e.firstName, e.lastName
ORDER BY totalRevenue DESC
LIMIT 1;

-- 5.2 每个销售员工负责多少客户、产生多少订单及销售额。
-- 由于连接到明细，客户和订单均须 DISTINCT；收入直接 SUM 明细金额。
SELECT e.employeeId, e.firstName, e.lastName,
       COUNT(DISTINCT c.customerId) AS customerCount,
       COUNT(DISTINCT o.orderId) AS orderCount,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS totalRevenue
FROM employee AS e
JOIN customer AS c ON c.salesRepEmployeeNumber = e.employeeId
JOIN orders AS o ON o.customerId = c.customerId
JOIN orderdetails AS od ON od.orderId = o.orderId
GROUP BY e.employeeId, e.firstName, e.lastName
ORDER BY totalRevenue DESC;

-- 5.3 各产品系列的销售数量与收入；需要通过 productId 连到产品系列。
SELECT p.productLine,
       SUM(od.quantityOrdered) AS unitsSold,
       ROUND(SUM(od.quantityOrdered * od.priceEach), 2) AS totalRevenue
FROM product AS p
JOIN orderdetails AS od ON od.productId = p.productId
GROUP BY p.productLine
HAVING SUM(od.quantityOrdered) > 0
ORDER BY totalRevenue DESC;

-- ============================================================
-- 06. SQL DML：INSERT、UPDATE、DELETE（注释内，防止误写原库）
-- ============================================================
-- 复制到数据库副本上练习。UPDATE/DELETE 一定先确认 WHERE；
-- 演示用 999999 作临时订单 ID，最后 ROLLBACK，不会保留改动。
/*
BEGIN TRANSACTION;

INSERT INTO orders (orderId, orderDate, requiredDate, status, customerId)
VALUES (999999, '2026-12-07', '2026-12-14', 'In Process', 103);

UPDATE orders
SET status = 'Shipped', shippedDate = '2026-12-08'
WHERE orderId = 999999;

DELETE FROM orders
WHERE orderId = 999999;

ROLLBACK;
*/

-- 若题目要求插入多列，请同时列出列名和值；未列出的 NOT NULL 列
-- 必须有默认值，否则 INSERT 会失败。这里 orders 的 requiredDate 不可空。

-- ============================================================
-- 07. 参数占位符：配合 Python sqlite3 使用（注释示意）
-- ============================================================
-- ? 和 :name 代表“值”，不能代替表名或列名。不要用字符串拼接用户输入。
/*
-- Python 中的匿名占位符：
-- cursor.execute("SELECT * FROM orders WHERE customerId = ?", (customer_id,))

-- Python 中的命名占位符：
-- cursor.execute("SELECT * FROM orders WHERE customerId = :id", {"id": customer_id})

-- SQL 本体示意（调用方负责绑定 :id）：
SELECT o.orderId, o.orderDate, o.status
FROM orders AS o
WHERE o.customerId = :id;
*/

-- ============================================================
-- 08. 交卷前快速自检
-- ============================================================
-- [ ] 选出的列能回答题目吗？题目问姓名时是否只输出了 ID？
-- [ ] 每条 JOIN 都有正确的 ON 外键 = 主键吗？
-- [ ] 连接明细后是否把订单/客户重复计数了？必要时用 COUNT(DISTINCT ...)。
-- [ ] WHERE 用来筛行、HAVING 用来筛组；GROUP BY 的单位正确吗？
-- [ ] 销售额是否用 quantityOrdered * priceEach，而不是 MSRP/buyPrice？
-- [ ] LEFT JOIN 是否被右表 WHERE 条件无意中变成了 INNER JOIN？
-- [ ] 日期和字符串是否加单引号？NULL 是否用 IS NULL？
-- [ ] 排序方向、LIMIT、并列结果及题目要求的列名/大小写是否正确？
