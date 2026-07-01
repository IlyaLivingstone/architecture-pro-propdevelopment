# Протоколы аутентификации и авторизации

## 1. Мобильное приложение → PropDevelopment

- **Протокол:** OAuth 2.0 / OpenID Connect через **auth-service-1 (Keycloak)**.
- **Механизм:** Authorization Code + PKCE (стандарт для мобильных клиентов).
- **Результат:** JWT access token; в токене — идентификатор пользователя, **tenant_id**, роли.
- **Проверка:** API Gateway валидирует токен перед передачей запроса в сервис умного дома.

## 2. PropDevelopment → платформа партнёра «Умный дом»

- **Протокол:** OAuth 2.0 **Client Credentials** (server-to-server).
- **Клиент:** smart-home-integration-app.
- **Scope:** только операции умного дома (управление устройствами, получение событий).
- Токен партнёра **не передаётся** в мобильное приложение.

## 3. Платформа партнёра → PropDevelopment

- **Протокол:** HTTPS **webhook** для событий доступа (открытие домофона, проезд через шлагбаум).
- **Защита:** подпись запроса (shared secret / HMAC) для подтверждения, что событие пришло от партнёра.

## 4. Внутренние вызовы (PropDevelopment)

- **smart-home-integration-app → CRM:** проверка, что собственник имеет право на объект/устройство.
- **smart-home-integration-app → auth-service-1:** валидация JWT (через Gateway или introspection).

## Сводка

| Связь | Протокол | Назначение |
|-------|----------|------------|
| Mobile App → Keycloak | OAuth 2.0 + OIDC + PKCE | Вход собственника |
| Mobile App → API Gateway | HTTPS + Bearer JWT | Команды умному дому |
| Integration App → Partner | OAuth 2.0 Client Credentials | Управление устройствами |
| Partner → API Gateway | HTTPS Webhook + подпись | События доступа |
| Integration App → CRM | HTTPS / REST (internal) | Проверка прав |
