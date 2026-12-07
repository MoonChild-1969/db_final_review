# Python · SQLite · Flask · HTTP 期末速查

适用：NYU Fall 2026 CSCI-UA.0060-001 的简短编程题。例子使用课程的 `cars.db` 和 `home 3` 工作区；SQL 字段名与实际数据库一致。考试讲义说编程题通常只需写 **1–6 行**，因此先看对应题型的小模板，再看完整流程。

## 1. 一眼看懂完整数据流

**浏览器 GET/POST → Flask 路由 → 读取 URL/表单参数 → Python 用 sqlite3 查询 → `fetchone()` / `fetchall()` → `render_template()` → HTTP 响应。**

| 题目问什么 | 常用写法 | 要记住 |
|---|---|---|
| URL 路径里的编号 `/orders/103` | `@app.route('/orders/<int:customer_id>')` | 参数传给同名函数形参，已转为整数 |
| GET 查询串 `?customer_id=103` | `request.args.get('customer_id')` | 得到的通常是字符串 |
| POST 表单字段 | `request.form.get('customer_id')` | 键来自 `<input name="customer_id">` |
| SQL 查询 | `conn.execute(sql, (customer_id,))` | `?` 绑定值；单元素元组必须有逗号 |
| 一条 / 多条结果 | `fetchone()` / `fetchall()` | `fetchone()` 可能返回 `None` |
| 显示网页 | `render_template('orders.html', orders=rows)` | `orders` 是模板收到的变量名 |

## 2. Python 需要会的最小部分

```python
def full_name(first, last):        # 定义函数与参数
    return f"{first} {last}"       # return 把值交给调用者；print 只负责输出

customer = {"id": 103, "name": "Atelier graphique"}  # 字典：用键取值
ids = [103, 112, 114]                                  # 列表：可循环
params = (103,)                                        # 单元素元组：逗号不能漏
```

从 URL 或表单读取到的数字可能是字符串。需要数值运算或校验时先转换，例如 `customer_id = int(request.form['customer_id'])`；空值或非数字会报错，实际路由应先验证。数据库查询结果可以是元组列表，也可以设 `row_factory` 后用列名读取。

## 3. SQLite：连接、执行、取结果

```python
import sqlite3

conn = sqlite3.connect("cars.db")  # 文件数据库；文件不存在时会新建空库，注意路径
conn.row_factory = sqlite3.Row     # 在创建游标/执行查询前设置，可按列名取值
cur = conn.execute(
    "SELECT orderId, orderDate, status FROM orders WHERE customerId = ?",
    (103,)                         # ? 的值放在序列里；不要拼进 SQL 字符串
)
one = cur.fetchone()               # 下一行；没有匹配时为 None
rest = cur.fetchall()              # 剩余所有行的列表
conn.close()                       # 查询结束后关闭连接
```

**若题目要全部行，直接 `rows = cur.fetchall()`；不要先 `fetchone()`，否则它会消耗第一行。** 设置 `sqlite3.Row` 后可用 `row['orderId']` 或 `row['status']`；否则默认按位置取，如 `row[0]`。

### 常见的 1–6 行查询答案

```python
with sqlite3.connect("cars.db") as conn:  # 若有未完成事务：正常退出提交、异常退出回滚
    conn.row_factory = sqlite3.Row
    rows = conn.execute(
        "SELECT orderId, status FROM orders WHERE customerId = ?", (customer_id,)
    ).fetchall()
conn.close()  # 注意：with conn 不会自动关闭连接
```

`sqlite3.connect(':memory:')` 创建只在本次连接中存在的内存库。`sqlite3.connect('file:cars.db?mode=ro', uri=True)` 以只读方式打开现有文件，适合检查数据。

### 参数化 SQL：位置与命名

```python
conn.execute("SELECT * FROM orders WHERE customerId = ?", (customer_id,))
conn.execute("SELECT * FROM orders WHERE customerId = :id", {"id": customer_id})
```

`?` / `:id` 只能代替**值**，不能代替表名或列名。不要写 `f"... WHERE customerId = {customer_id}"` 来接收用户输入。多个 `?` 按顺序传值：`(status, customer_id)`。

### 增删改：在练习数据库副本上使用

```python
conn = sqlite3.connect("cars.db")
conn.execute("INSERT INTO orders (orderId, orderDate, requiredDate, status, customerId) VALUES (?, ?, ?, ?, ?)",
             (999999, "2026-12-07", "2026-12-14", "In Process", 103))
conn.execute("UPDATE orders SET status = ? WHERE orderId = ?", ("Shipped", 999999))
conn.execute("DELETE FROM orders WHERE orderId = ?", (999999,))
conn.commit()   # 把未提交的修改写入数据库；出错时可 rollback()
conn.close()
```

`UPDATE` / `DELETE` 必须核对 `WHERE`，否则可能改动全表。`conn.execute(...)` 可直接返回游标；需要逐步操作时也可 `cur = conn.cursor(); cur.execute(...)`。

## 4. Flask：最小应用、路由、返回值

```python
from flask import Flask, render_template, request, redirect, url_for, abort
import sqlite3

app = Flask(__name__)

@app.route("/")                         # 默认处理 GET /
def index():
    return render_template("index.html") # 默认从同级 templates/ 文件夹找模板

@app.route("/hello/<name>")              # 动态路径：name 为字符串
def hello(name):
    return f"Hello, {name}"              # 也可直接返回字符串
```

路由函数常见返回方式：字符串、`render_template(...)` 生成的 HTML、`redirect(url_for('index'))` 跳转、`('Not found', 404)` 指定状态码。若记录不存在，也可 `abort(404)`。`url_for()` 传的是**函数名**，不是 URL 字符串。

### 路径参数 + SQLite + 页面：直接对应 `home 3/app.py`

```python
@app.route("/orders/<int:customer_id>")
def show_orders(customer_id):
    conn = sqlite3.connect("cars.db")
    conn.row_factory = sqlite3.Row
    rows = conn.execute("SELECT orderId, orderDate, status FROM orders WHERE customerId = ?",
                        (customer_id,)).fetchall()
    conn.close()
    return render_template("orders.html", orders=rows, customerId=customer_id)
```

对应的 `templates/orders.html` 可用 `{{ customerId }}` 输出编号、`{% for o in orders %}` 循环订单。模板中的 `orders`、`customerId` 名称必须和 `render_template` 的关键字一致。

## 5. HTTP GET / POST：请求数据从哪里来

| | GET | POST |
|---|---|---|
| 常见用途 | 读取页面、搜索、筛选 | 提交表单、请求创建或修改 |
| 数据位置 | URL 查询串，例如 `?name=Ford` | 请求体中的表单字段 |
| Flask 读取 | `request.args.get('name')` | `request.form.get('name')` |
| HTML 表单 | `<form method="get">` | `<form method="post">` |

POST 数据不显示在 URL 查询串中，但**仍需 HTTPS 保护传输**。HTML 表单直接使用 GET 或 POST；Flask 路由必须允许所需方法，默认只有 GET。表单的 `name` 决定提交给服务器的键；`id` 主要用于标签关联等页面用途。

### GET：从查询串搜索产品

```python
@app.route("/search")
def search():
    word = request.args.get("name", "")           # /search?name=Ford
    conn = sqlite3.connect("cars.db")
    conn.row_factory = sqlite3.Row
    rows = conn.execute("SELECT productName FROM product WHERE productName LIKE ?",
                        (f"%{word}%",)).fetchall() # 通配符放在参数值里
    conn.close()
    return render_template("search.html", products=rows)
```

### POST：浏览器表单 → Flask → SQLite → 页面

下面的表单可放在 `templates/find_orders.html`，与随后的 GET 分支配套。

```html
<form method="post" action="/find-orders">
  <label for="cid">Customer ID</label>
  <input id="cid" name="customer_id" type="number" required>
  <button type="submit">Search</button>
</form>
```

```python
@app.route("/find-orders", methods=["GET", "POST"])
def find_orders():
    if request.method == "POST":
        raw_id = request.form.get("customer_id", "")  # 键必须与 input 的 name 相同
        if not raw_id.isdigit():
            return "Invalid customer ID", 400
        return redirect(url_for("show_orders", customer_id=int(raw_id)))
    return render_template("find_orders.html")        # GET 显示空表单
```

这里 POST 路由把输入转到 `/orders/<int:customer_id>`；目标路由执行数据库查询。若题目要求 POST 路由自身查库，可在 `if` 分支中使用上面的 `conn.execute(..., (int(raw_id),))`，然后 `render_template(...)`。

## 6. 考试短答模板与易错点

| 题目措辞 | 最短思路 |
|---|---|
| “导入 Flask/SQLite” | `from flask import Flask, render_template, request`；`import sqlite3` |
| “连接数据库并取所有订单” | `conn = sqlite3.connect('cars.db')` → `conn.execute('SELECT ...', (...,)).fetchall()` → `conn.close()` |
| “取一个值/一行” | `fetchone()`；先判断 `row is not None` |
| “URL 中的客户 ID” | `@app.route('/orders/<int:customer_id>')` + `def ... (customer_id):` |
| “GET 的查询参数” | `request.args.get('customer_id')` |
| “POST 的表单参数” | `request.form.get('customer_id')`，并在路由写 `methods=['GET', 'POST']` |
| “把数据传给页面” | `return render_template('orders.html', orders=rows)` |
| “写入后生效” | `conn.commit()`；失败时 `conn.rollback()`；最后 `conn.close()` |

最常见错误：把 `(id,)` 写成 `(id)`；忘记 `commit()`；以为 `with conn` 会关闭连接；把 `request.args` 与 `request.form` 混用；把 HTML 的 `id` 当成服务器接收的 `name`；模板变量名与 Python 传入名不一致；查询多条结果却用 `fetchone()`；未对用户输入使用 SQL 参数绑定。

## 核对来源

- 本地课件：`class_22_python_sql.pdf`、`class_23_python_flask.pdf`、`class_25_http_requests.pdf`、`class_25_html_forms.pdf`、`final_exam_prep.pdf`。
- 本地期末工作区：`home 3/app.py` 和 `home 3/templates/`。
- [Python sqlite3 官方文档](https://docs.python.org/3/library/sqlite3.html)：连接、占位符、事务与 `with` 的行为。
- [Flask Quickstart](https://flask.palletsprojects.com/en/stable/quickstart/)：路由、`request.args` / `request.form`、模板与返回值。
