# ADR-002：技术栈

状态：有效。

| 层级 | 选型 | 备选（未选） |
|------|------|--------------|
| 客户端框架 | **Flutter 3.x (Dart 3)** | React Native, Tauri |
| 状态管理 | **Riverpod 3** | Provider, Bloc |
| 路由 | **go_router** | Navigator 2.0 |
| 本地数据库 | **drift (SQLite ORM)** | sqflite, floor |
| 图表 | **fl_chart** | syncfusion, ECharts |
| 服务端 | **Python + FastAPI** | Node.js+Fastify, Go |
| 服务端 DB | **PostgreSQL + SQLAlchemy** | MySQL |
| 认证 | **JWT access + refresh token** | OAuth2 |
| 测试 | **flutter_test + mocktail**；pytest（服务端） | |

**选 Flutter 而非 Tauri+React Native 的理由**：
- 单代码库覆盖全部平台，减少维护成本
- drift SQLite ORM 成熟稳定
- 个人项目不需要 Web 端，Flutter Web 短板不相关
- 中国 Flutter 生态活跃

**选 FastAPI 而非 Node.js+Fastify 的理由**：
- Python 生态在 OCR 和 AI 方面有天然优势
- FastAPI 自带 OpenAPI 文档，类型安全
- SQLAlchemy ORM 成熟稳定
