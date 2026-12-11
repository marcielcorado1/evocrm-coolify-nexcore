# Auto-patches do EvoCRM — executado no boot do serviço crm (command do compose).
# Vive no volume evocrm_storage para sobreviver a redeploys.
# Idempotente: só altera se o padrão antigo existir.
PATCHES = [
  {
    file: '/app/app/controllers/webhooks/whatsapp_controller.rb',
    subs: [["params[:data].present? &&", "!params[:data].nil? &&"]]
  },
  {
    # e-mail de transcrição do widget em português (data dd/mm/aaaa e "Anexos")
    file: '/app/app/views/mailers/conversation_reply_mailer/conversation_transcript.html.erb',
    subs: [
      ["strftime('%b %d, %I:%M %p %Z')", "strftime('%d/%m/%Y %H:%M')"],
      ["<p>Attachments:</p>", "<p>Anexos:</p>"]
    ]
  },
  {
    file: '/app/app/controllers/api/v1/evolution_go/qrcodes_controller.rb',
    subs: [
      ["parsed_response['data']['Qrcode']", "(parsed_response['data']['Qrcode'] || parsed_response['data']['qrcode'])"],
      ["parsed_response['data']['Code']",   "(parsed_response['data']['Code'] || parsed_response['data']['code'])"]
    ]
  }
]

# Widget: o botão "Enviar por email" chama POST /widget/messages/email_transcript,
# mas o backend só tem POST /widget/conversations/transcript (erro 404/405 no chat).
# Cria o caminho que o widget chama, apontando para a ação que já existe.
ROUTES_FILE = '/app/config/routes.rb'
if File.exist?(ROUTES_FILE)
  r = File.read(ROUTES_FILE, encoding: 'UTF-8')
  if r.include?('email_transcript')
    puts "[boot_patches] ok (já aplicado): rota widget email_transcript"
  else
    anchor = /(namespace :widget do\n(?:(?!\n\s*end\n).)*?)(\n(\s*)resources :messages, only: \[:index, :create, :update\]\n)/m
    if r.match?(anchor)
      r = r.sub(anchor) do
        pre, line, ind = $1, $2, $3
        "#{pre}#{line}#{ind}post 'messages/email_transcript', to: 'conversations#transcript'\n"
      end
      File.write(ROUTES_FILE, r)
      puts "[boot_patches] aplicado: rota widget email_transcript"
    else
      puts "[boot_patches] AVISO: rota widget email_transcript não aplicada (routes.rb mudou)"
    end
  end
end

PATCHES.each do |p|
  next unless File.exist?(p[:file])
  s = File.read(p[:file], encoding: 'UTF-8')
  changed = false
  p[:subs].each do |old, new|
    next if s.include?(new)   # já aplicado
    next unless s.include?(old)
    s = s.gsub(old, new)
    changed = true
  end
  # fallback do parse fora de data (qrcodes_controller)
  if p[:file].include?('qrcodes')
    s2 = s.gsub(/parsed_response\['Qrcode'\](?! \|\|)/, "(parsed_response['Qrcode'] || parsed_response['qrcode'])")
    s2 = s2.gsub(/parsed_response\['Code'\](?! \|\|)/, "(parsed_response['Code'] || parsed_response['code'])")
    changed ||= (s2 != s)
    s = s2
  end
  if changed
    File.write(p[:file], s)
    puts "[boot_patches] aplicado: #{p[:file]}"
  else
    puts "[boot_patches] ok (já aplicado): #{p[:file]}"
  end
end
