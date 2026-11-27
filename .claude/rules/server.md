---
paths:
- "server/**/*.py"
---

# 后端开发规则 (FastAPI + SQLAlchemy)

## 1. 架构分层与职责（严格遵守）
- **Schema 层 (`schemas/`)**：仅包含 Pydantic 模型，定义出入参。Pydantic v2 必须使用 `model_config = ConfigDict(from_attributes=True)` 替代 v1 的 `class Config`。
- **Service 层 (`services/`)**：核心业务逻辑。**严禁**直接处理 HTTP 请求对象 (Request)，**严禁**直接执行 SQL，调用 CRUD 层获取数据。
- **API 层 (`api/`)**：仅负责路由注册、依赖注入 (`deps.py`) 及参数校验。**严禁**包含直接执行的 SQL。
- **Model 层 (`models/`)**：仅包含 ORM 模型。所有主业务表必须包含 `created_at`，可变表（如 User、Report）必须包含 `updated_at`，只追加的结果表（如 ParseResult）可省略。
- **Crud 层 (`crud/`)**：仅包含数据库读写操作。

## 2. 日志规范
- **强制要求**：统一使用 `loguru` (`from loguru import logger`)，**严禁**在代码中使用 `print()`。
- **配置与脱敏**：配置位于 `app/core/logger.py`。密码、支付信息、Token 等隐私字段绝对禁止写入日志。用户输入使用 `logger.debug` 级别。

## 3. 代码生成规范
- 拒绝生成单文件巨石代码。必须按目录结构拆分 (如 `# File: app/services/xxx.py`)。
- 所有路由函数必须有明确的类型提示，并用 `Depends` 注入 DB / Current User。
- 复杂接口必须编写 `summary` 和 `description` 注释。
```