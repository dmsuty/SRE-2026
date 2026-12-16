# ДЗ 3. Метрики и алерты оформления заказа

[Pull request с реализацией](https://github.com/dmsuty/sre-observability-lab/pull/1) открыт в форке учебного стенда.

В backend добавлен счётчик исходов оформления заказа. Три правила следят за техническими сбоями оплаты, отсутствием покупок при наличии попыток и массовыми отказами карт.

- [Отчёт, команды для запуска и runbook](https://github.com/dmsuty/sre-observability-lab/blob/hw3/HW3.md)
- [Запросы, логи и трейсы](https://github.com/dmsuty/sre-observability-lab/tree/hw3/evidence)
- [Уведомления firing и resolved с указанием получателя](https://github.com/dmsuty/sre-observability-lab/blob/hw3/evidence/alerts.jsonl)
