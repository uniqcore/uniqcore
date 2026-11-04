# UniqCore
1. `resources/[uq]` klasörünü sunucunun resources dizinine kopyala (oxmysql ayrıca kurulmalı).
2. `sql/uqcore.sql` dosyasını ardından diğer `sql/*.sql` dosyalarını içe aktar.
3. `server.cfg.example` sırasını kullan.
4. Üçüncü parti qb scriptleri için `uq-core` içinde `provide 'qb-core'` var; event isimleri (`QBCore:`) için ayrıca shim gerekir.
Not: QB.Phone gibi dahili JS değişken adları bilerek değiştirilmedi (davranışı etkilemez).
