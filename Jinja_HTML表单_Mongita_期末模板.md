# Jinja、HTML 表单与 Mongita：期末模板

适用：NYU CSCI-UA.0060-001 期末编程题。以课程 `home 3` 页面、HTML forms 及 Mongita 课件为主；代码中的中文注释说明每一步。考试若只需写 1–6 行，直接取对应小模板即可。

## 1. Jinja：先记住三种标记

| 写法 | 用途 | 例子 |
|---|---|---|
| `{{ 表达式 }}` | 把值输出到 HTML | `{{ cust.customerName }}` |
| `{% 指令 %}` | 控制结构，不直接输出 | `{% if orders %}`、`{% for o in orders %}` |
| `{# 注释 #}` | 模板注释，渲染后不显示 | `{# 给开发者看的说明 #}` |

Flask 用 `render_template("orders.html", orders=rows, customerId=customer_id)` 传值时，模板里变量名必须是 `orders` 和 `customerId`。Jinja 可用 `o.orderId` 读取对象属性或字典键；对 Mongita 返回的字典，也可明确写 `o['orderId']`。HTML 输出默认会自动转义；不要为了显示普通数据随意加 `|safe`。

### A. 基础页 `templates/base.html`

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>{% block title %}课程示例{% endblock %}</title>
</head>
<body>
  <h1>课程示例</h1>
  <nav><a href="{{ url_for('index') }}">首页</a></nav>
  {% block content %}{% endblock %}
</body>
</html>
```

`block` 是子页可以替换的区域；`url_for('index')` 中的 `index` 是 Flask 路由函数名。课程 `home 3/templates/base.html` 也是这个继承结构。

### B. 子页：继承、条件、循环、空结果

```html
{% extends "base.html" %}

{% block title %}订单列表{% endblock %}

{% block content %}
  <h2>Customer {{ customerId }}</h2>

  {% if orders|length == 0 %}
    <p>没有订单。</p>
  {% else %}
    <ul>
      {% for o in orders %}
        <li>{{ loop.index }}. 订单 {{ o.orderId }}：{{ o.status }}</li>
      {% endfor %}
    </ul>
  {% endif %}
{% endblock %}
```

`|length` 求列表长度；`loop.index` 从 1 开始计数。`{% extends %}` 放在子模板最前面；`for`、`if`、`block` 分别用 `endfor`、`endif`、`endblock` 结束。

### C. 期末题型：只在额度大于 100000 时显示

```html
{% if cust.creditLimit > 100000 %}
  <p>Credit limit: {{ cust.creditLimit }}</p>
{% endif %}
```

配套 Python：`return render_template("customerInfo.html", cust=customer)`。这里 `cust` 必须与传入模板的关键字一致；`creditLimit` 必须与数据字段一致。课程 `home 3/templates/customerInfo.html` 用的正是这个条件。

### D. 常见页面元素

```html
<h2>{{ title }}</h2> <!-- 标题：title 由 Flask 传入 -->
<img src="{{ url_for('static', filename='car.jpg') }}" alt="汽车"> <!-- static/car.jpg -->
<a href="{{ url_for('show_orders', customer_id=103) }}">查看订单</a> <!-- 路由链接 -->
```

## 2. HTML 表单：字段名如何进入 Flask

### A. GET 表单：搜索或筛选

`templates/search.html`：

```html
<form action="{{ url_for('search') }}" method="get">
  <label for="query">关键词</label>
  <input id="query" name="q" type="text" value="{{ q or '' }}">
  <button type="submit">搜索</button>
</form>
```

```python
@app.route("/search")
def search():
    q = request.args.get("q", "")  # GET 查询串：?q=Ford；键来自 input 的 name
    return render_template("search.html", q=q)
```

### B. POST 表单：提交数据

`templates/add_student.html`：

```html
<form action="{{ url_for('add_student') }}" method="post">
  <label for="student-name">姓名</label>
  <input id="student-name" name="student_name" type="text" required>

  <label for="student-age">年龄</label>
  <input id="student-age" name="student_age" type="number" min="0" required>

  <button type="submit">提交</button>
</form>
```

```python
@app.route("/add-student", methods=["GET", "POST"])
def add_student():
    if request.method == "POST":
        name = request.form.get("student_name", "").strip()  # POST 表单；键等于 name 属性
        age_text = request.form.get("student_age", "")       # 表单值先以字符串读入
        if not name or not age_text.isdigit():                # 服务器仍要检查输入
            return "请输入姓名和非负整数年龄", 400
        age = int(age_text)
        students.insert_one({"Name": name, "Age": age})       # students 是下文的 Mongita 集合
        return redirect(url_for("student_list"))              # 提交后跳转，避免刷新重复提交
    return render_template("add_student.html")
```

| HTML 部分 | 作用 | Flask 对应 |
|---|---|---|
| `action="..."` | 提交到哪个地址 | `@app.route(...)` 的 URL |
| `method="get"` | 数据进入 URL 查询串 | `request.args.get("字段名")` |
| `method="post"` | 数据进入表单请求体 | `request.form.get("字段名")`；路由需允许 `POST` |
| `name="student_age"` | 提交时使用的键 | `request.form.get("student_age")` |
| `id="student-age"` | 供标签、样式等引用 | `<label for="student-age">` |
| `required` | 浏览器端阻止空值提交 | 服务端仍需验证 |

GET 与 POST 的选择看题目语境：读取、搜索常用 GET；创建或修改数据常用 POST。**`id` 与 `name` 可以不同；服务器读取的是 `name`。**

## 3. Mongita：文档数据库的最小操作

Mongita 集合中的一条记录叫**文档**，在 Python 中以字典表示；一个集合相当于一组文档。以下字段名要按题目给出的数据改写，大小写也要一致。课程示例的 `students` 文档使用 `Name`、`Age`；期末样题的 `orders` 使用 `shippedDate`。

### A. 连接、选择数据库和集合

```python
from mongita import MongitaClientMemory  # 内存版：适合临时练习；程序结束数据消失

client = MongitaClientMemory()
db = client.exam_db                  # 选择数据库 exam_db
students = db.students               # 选择集合 students
```

需要跨次运行保存数据时，可改用 `from mongita import MongitaClientDisk` 和 `client = MongitaClientDisk()`；默认位置是用户目录的 `.mongita`。数据库与集合也可用方括号选择：`db = client["exam_db"]`、`students = db["students"]`。

### B. 插入：`insert_one` / `insert_many`

```python
students.insert_one({"Name": "Danny", "Age": 39})  # 插入一条字典文档
students.insert_many([                         # 列表里放多条文档
    {"Name": "Maria", "Age": 21},
    {"Name": "James", "Age": 25},
])
```

Mongita 会为没有 `_id` 的文档生成 `_id`。插入、更新和删除会改变数据；练习时使用临时集合或副本。

### C. 读取：`find_one` / `find` / `count_documents`

```python
one = students.find_one({"Name": "Danny"})      # 第一条匹配文档；没有时为 None
older = students.find({"Age": {"$gt": 30}})  # 游标：Age 严格大于 30
first_three = list(students.find().limit(3)) # 限制最多三条，再转为列表
all_students = list(students.find({}))        # 空条件 {}：全部文档
how_many = students.count_documents({"Name": "Danny"})  # 匹配数量

if one is not None:
    print(one["Age"])                       # 文档是字典，按键读取字段
```

`find()` 返回可迭代的游标，不是单条字典；可以直接 `for s in students.find(...):`。常见比较符：`$gt` 大于、`$gte` 大于等于、`$lt` 小于、`$lte` 小于等于、`$ne` 不等于、`$in` 属于给定列表。

### D. 期末样题：指定日期后发货的订单

```python
lateOrders = orders.find({
    "shippedDate": {"$gt": "2004-01-01"}  # 课程样题的日期条件
})
```

这里沿用样题的 ISO 格式日期字符串。若题目把日期存成这种统一的 `YYYY-MM-DD` 字符串，字典序比较与日期先后顺序一致；若字段类型或格式不同，应按实际数据调整。

### E. 更新与删除

```python
students.update_one({"Name": "Danny"}, {"$set": {"Age": 40}})  # 修改一条匹配文档
students.delete_one({"Name": "James"})                    # 删除一条匹配文档
```

第一个字典是**筛选条件**；更新时第二个字典才是操作，`$set` 表示设置字段值。`update_one` / `delete_one` 只影响一条匹配文档。

### F. `and` / `or`：按课程课件用 Python 过滤

课程 Mongita 课件的逻辑运算示例先 `find()`，再用 Python 列表推导式筛选：

```python
all_students = list(students.find())
either = [s for s in all_students
          if s["Age"] > 26 or s["Name"] == "Danny"]  # 满足任意一个条件
both = [s for s in all_students
        if s["Age"] > 26 and s["Name"] == "Danny"]    # 两个条件都满足
```

Mongita 只实现部分 MongoDB/PyMongo 功能；课件没有用 Mongita 查询字典中的 `$or`、`$and`。考试按课程示例写 Python 的 `or` / `and` 最稳妥。`$regex`、聚合管道等 MongoDB 写法也不要默认当作 Mongita 支持的语法。

## 4. 一眼对照：SQL 与 Mongita

| 要做什么 | SQL | Mongita |
|---|---|---|
| 找年龄 > 30 | `SELECT * FROM students WHERE Age > 30;` | `students.find({"Age": {"$gt": 30}})` |
| 只取第一条 | `... LIMIT 1` | `students.find_one({...})` |
| 统计数量 | `SELECT COUNT(*) ...` | `students.count_documents({...})` |
| 添加一条 | `INSERT INTO ...` | `students.insert_one({...})` |
| 修改一条 | `UPDATE ... SET ... WHERE ...` | `students.update_one(条件, {"$set": 修改})` |
| 删除一条 | `DELETE FROM ... WHERE ...` | `students.delete_one(条件)` |

## 5. 考前检查

- Jinja 控制语句是否闭合；子模板里的内容是否放进 `block content`。
- `render_template()` 传入的变量名，是否与模板里使用的名字完全一致。
- 表单的 `name`，是否与 `request.args` 或 `request.form` 的键完全一致；POST 路由是否写了 `methods=["GET", "POST"]` 或 `methods=["POST"]`。
- `find_one()` 可能是 `None`；`find()` 是游标。字典字段区分大小写。
- Mongita 查询运算符以 `$` 开头并写成字符串，如 `{"Age": {"$gt": 30}}`；更新操作用 `{"$set": {...}}`。

**依据：**课程本地文件 `class_25_html_forms.pdf`、`class_26_mongita_python.pdf`、`class_26_sql_vs_mongodb.pdf`、`final_exam_prep.pdf`、`home 3/templates/`；语法边界另核对 [Jinja 官方文档](https://jinja.palletsprojects.com/en/stable/templates/)、[Flask 官方快速入门](https://flask.palletsprojects.com/en/stable/quickstart/) 和 [Mongita 官方说明](https://github.com/scottrogowski/mongita)。
