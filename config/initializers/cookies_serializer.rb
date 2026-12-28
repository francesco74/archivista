# Cookie firmati e cifrati (sessione) in JSON, come archimista. Senza questa riga Rails, in
# assenza di config.load_defaults, usa Marshal: chi conoscesse SECRET_KEY_BASE potrebbe far
# eseguire codice al server con un cookie costruito ad arte. I vecchi cookie in Marshal non
# vengono letti (la sessione riparte vuota: archivista non ha login).
Rails.application.config.action_dispatch.cookies_serializer = :json
