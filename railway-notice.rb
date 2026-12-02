# Serves the page railway-entrypoint.sh describes when Spree can't start: 200 everywhere except
# /api, which answers 503 so API clients don't take the page for an answer.
require "cgi"
require "socket"

title = CGI.escapeHTML(ENV.fetch("NOTICE_TITLE"))
body = CGI.escapeHTML(ENV.fetch("NOTICE_BODY"))
page = <<~HTML
  <!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
  <title>#{title}</title>
  <body style="font:16px/1.5 system-ui,sans-serif;max-width:40em;margin:4em auto;padding:0 1em">
  <h1>#{title}</h1><p>#{body}</p></body>
HTML

trap("TERM") { exit! 0 }
server = TCPServer.new("::", ENV.fetch("PORT", "3000").to_i)
loop do
  Thread.start(server.accept) do |client|
    request = client.gets.to_s
    while (line = client.gets) && line != "\r\n"; end
    status = request.split[1].to_s.start_with?("/api") ? "503 Service Unavailable" : "200 OK"
    client.write "HTTP/1.1 #{status}\r\ncontent-type: text/html; charset=utf-8\r\nx-spree-notice: 1\r\n" \
                 "content-length: #{page.bytesize}\r\nconnection: close\r\n\r\n#{page}"
  rescue SystemCallError, IOError
    nil
  ensure
    client&.close
  end
end
