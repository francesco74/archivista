# Header di sicurezza aggiunti a quelli predefiniti di Rails
# (X-Frame-Options SAMEORIGIN, X-Content-Type-Options nosniff, X-XSS-Protection).
# La CSP non limita gli script inline: impedisce solo l'inclusione in frame di altri siti,
# i plugin, la modifica di <base> e l'invio di form altrove.
Rails.application.config.action_dispatch.default_headers.merge!(
  'Referrer-Policy' => 'strict-origin-when-cross-origin',
  'Permissions-Policy' => 'camera=(), microphone=(), geolocation=()',
  'Content-Security-Policy' => "frame-ancestors 'self'; object-src 'none'; base-uri 'self'; form-action 'self'"
)
