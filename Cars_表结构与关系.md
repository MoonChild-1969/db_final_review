# Classic Cars：表结构与关联速查

依据 `db_final/cars.db` 的实际 SQLite schema 核对。表名、列名保留数据库中的原始拼写；`orderdetails` 是一个单词，`orders` 是复数。以下是文字版关系说明，暂不画 ERD。

## 先记住五条连接线

| 从表的外键 | 指向表的主键 | 关系与用途 |
|---|---|---|
| `employee.officeCode` | `office.officeCode` | 一个办公室有多名员工 |
| `customer.salesRepEmployeeNumber` | `employee.employeeId` | 一名销售员工可负责多名客户；客户此列可为 `NULL` |
| `orders.customerId` | `customer.customerId` | 一个客户可有多笔订单 |
| `orderdetails.orderId` | `orders.orderId` | 一笔订单可有多条明细 |
| `orderdetails.productId` | `product.productId` | 一个产品可出现在多条订单明细中 |

常用路径：`employee → customer → orders → orderdetails → product`。例如，求员工销售额时，从 `employee` 经过 `customer` 和 `orders` 连到 `orderdetails`，在明细行计算 `quantityOrdered * priceEach`，再按员工分组求和。`employee.reportsTo` 看起来是上级员工编号，但**原 schema 没有为它声明外键**；如题目要求经理关系，可自行用 `employee` 自连接，并说明连接条件。

## 六张表的全部字段

下表的 `PK` 为主键，`FK` 为已声明的外键；`可空` 依据 `CREATE TABLE` 判断。类型是原数据库中的声明，SQLite 对这些类型采用自身的类型规则。

### `office`：办公室（7 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `officeCode` | `varchar(10)` | PK | 办公室编号 |
| `city` | `varchar(50)` | 不可空 | 城市 |
| `phone` | `varchar(50)` | 不可空 | 电话 |
| `addressLine1` | `varchar(50)` | 不可空 | 地址第一行 |
| `addressLine2` | `varchar(50)` | 可空 | 地址第二行 |
| `state` | `varchar(50)` | 可空 | 州或地区 |
| `country` | `varchar(50)` | 不可空 | 国家 |
| `postalCode` | `varchar(15)` | 不可空 | 邮编 |
| `territory` | `varchar(10)` | 不可空 | 销售区域 |

### `employee`：员工（23 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `employeeId` | `int(11)` | PK | 员工编号 |
| `lastName` | `varchar(50)` | 不可空 | 姓 |
| `firstName` | `varchar(50)` | 不可空 | 名 |
| `extension` | `varchar(10)` | 不可空 | 电话分机 |
| `email` | `varchar(100)` | 不可空 | 邮箱 |
| `officeCode` | `varchar(10)` | FK → `office.officeCode` | 所属办公室 |
| `reportsTo` | `int(11)` | 可空；非声明 FK | 上级员工编号 |
| `jobTitle` | `varchar(50)` | 不可空 | 职位 |

### `customer`：客户（122 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `customerId` | `int(11)` | PK | 客户编号 |
| `customerName` | `varchar(50)` | 不可空 | 客户名称 |
| `contactLastName` | `varchar(50)` | 不可空 | 联系人姓 |
| `contactFirstName` | `varchar(50)` | 不可空 | 联系人名 |
| `phone` | `varchar(50)` | 不可空 | 电话 |
| `addressLine1` | `varchar(50)` | 不可空 | 地址第一行 |
| `addressLine2` | `varchar(50)` | 可空 | 地址第二行 |
| `city` | `varchar(50)` | 不可空 | 城市 |
| `state` | `varchar(50)` | 可空 | 州或地区 |
| `postalCode` | `varchar(15)` | 可空 | 邮编 |
| `country` | `varchar(50)` | 不可空 | 国家 |
| `salesRepEmployeeNumber` | `int(11)` | 可空；FK → `employee.employeeId` | 负责销售的员工编号 |
| `creditLimit` | `decimal(10,2)` | 可空 | 信用额度 |

### `orders`：订单（326 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `orderId` | `int(11)` | PK | 订单编号 |
| `orderDate` | `date` | 不可空 | 下单日期 |
| `requiredDate` | `date` | 不可空 | 要求交付日期 |
| `shippedDate` | `date` | 可空 | 发货日期；未发货可为 `NULL` |
| `status` | `varchar(15)` | 不可空 | 订单状态 |
| `comments` | `text` | 可空 | 备注 |
| `customerId` | `int(11)` | FK → `customer.customerId` | 下单客户 |

### `orderdetails`：订单明细（2,996 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `orderId` | `int(11)` | 复合 PK 第 1 列；FK → `orders.orderId` | 所属订单 |
| `productId` | `varchar(15)` | 复合 PK 第 2 列；FK → `product.productId` | 对应产品 |
| `quantityOrdered` | `int(11)` | 不可空 | 购买数量 |
| `priceEach` | `decimal(10,2)` | 不可空 | 该订单明细的单价 |
| `orderLineNumber` | `smallint(6)` | 不可空 | 订单内的行号 |

`orderdetails` 的主键是 **(`orderId`, `productId`)**，不是单独的 `orderId`。计算实际销售额要用 `priceEach`，不要误用 `product.buyPrice` 或 `product.MSRP`。

### `product`：产品（110 行）

| 字段 | 类型 | 约束 | 中文含义 |
|---|---|---|---|
| `productId` | `varchar(15)` | PK | 产品编号 |
| `productName` | `varchar(70)` | 不可空 | 产品名称 |
| `productLine` | `varchar(50)` | 不可空 | 产品系列 |
| `productScale` | `varchar(10)` | 不可空 | 模型比例 |
| `productVendor` | `varchar(50)` | 不可空 | 供应商 |
| `productDescription` | `text` | 不可空 | 产品描述 |
| `quantityInStock` | `smallint(6)` | 不可空 | 库存数量 |
| `buyPrice` | `decimal(10,2)` | 不可空 | 采购价格 |
| `MSRP` | `decimal(10,2)` | 不可空 | 建议零售价 |

## 做题时先定位字段

| 问题中的词 | 对应字段或计算 |
|---|---|
| 客户姓名、国家、信用额度 | `customer.customerName`、`country`、`creditLimit` |
| 员工姓名、销售代表 | `employee.firstName`、`lastName`；通过 `customer.salesRepEmployeeNumber` 连接 |
| 订单日期、发货日期、状态 | `orders.orderDate`、`shippedDate`、`status` |
| 产品名称、系列、库存 | `product.productName`、`productLine`、`quantityInStock` |
| 某条明细的销售额 | `orderdetails.quantityOrdered * orderdetails.priceEach` |
| 某订单/客户/员工的总销售额 | 先连到 `orderdetails`，再 `SUM(quantityOrdered * priceEach)`，按目标实体分组 |

## 来源

- 本地 `cars.db` 的 `sqlite_master`、`PRAGMA table_info` 与 `PRAGMA foreign_key_list`。
- 课程 `final_exam_prep.pdf` 与 `home 3/join_demo.sql` 中的销售额例题。
