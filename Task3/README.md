# Задание 3. Интеграция «Умный дом»

Управление интеллектуальным домофоном и шлагбаумом через мобильное приложение собственников.

## Состав решения

| Файл | Описание |
|------|----------|
| [c4-context-diagram.puml](c4-context-diagram.puml) / [C4_Context.svg](C4_Context.svg) | Диаграмма контекста C4 |
| [c4-container-diagram.puml](c4-container-diagram.puml) / [C4_Container.svg](C4_Container.svg) | Доработанная диаграмма контейнеров |
| [001-security-requirements.md](001-security-requirements.md) | Требования к безопасности |
| [002-authentication-authorization-protocols.md](002-authentication-authorization-protocols.md) | Протоколы auth |
| [003-system-interaction-organization.md](003-system-interaction-organization.md) | Организация взаимодействия |

## Изменения в архитектуре

**Новые контейнеры** (подсистема «Умный дом»):

- **API Gateway** — единая точка входа для mobile app
- **smart-home-integration-app** — интеграция с партнёром, проверка прав
- **smart-home-db** — биометрия, номера авто, события доступа
- **audit-log-service** — аудит операций

**Внешняя система:** платформа партнёра «Умный дом» (управление домофонами и шлагбаумами).

**Связи с существующим ландшафтом:** mobile app → Gateway; Keycloak — аутентификация; CRM — проверка прав; tenant-core-app — параллельно обслуживает ЖКУ.

## Ключевые решения

- Единый **API Gateway** вместо разрозненных политик API
- **OAuth 2.0** для пользователей и **Client Credentials** для партнёра
- Изоляция данных по **tenant_id**
- **Webhook** для событий от партнёра
