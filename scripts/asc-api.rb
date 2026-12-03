#!/usr/bin/env ruby
require 'openssl'
require 'json'
require 'base64'
require 'net/http'
require 'uri'

key_id = ENV.fetch('ASC_KEY_ID')
issuer_id = ENV.fetch('ASC_ISSUER_ID')
key_path = ENV.fetch('ASC_KEY_PATH')
method = (ARGV[0] || 'GET').upcase
path = ARGV[1] or abort 'Usage: asc-api.rb METHOD PATH [JSON]'
payload = ARGV[2]

def b64(value)
  Base64.urlsafe_encode64(value, padding: false)
end

now = Time.now.to_i
header = b64({ alg: 'ES256', kid: key_id, typ: 'JWT' }.to_json)
claims = b64({ iss: issuer_id, iat: now, exp: now + 1200, aud: 'appstoreconnect-v1' }.to_json)
key = OpenSSL::PKey.read(File.read(key_path))
der = key.sign(OpenSSL::Digest::SHA256.new, "#{header}.#{claims}")
sequence = OpenSSL::ASN1.decode(der)
r = sequence.value[0].value.to_i.to_s(16).rjust(64, '0')
s = sequence.value[1].value.to_i.to_s(16).rjust(64, '0')
token = "#{header}.#{claims}.#{b64([r + s].pack('H*') )}"
uri = URI("https://api.appstoreconnect.apple.com#{path}")
request = case method
          when 'GET' then Net::HTTP::Get.new(uri)
          when 'POST' then Net::HTTP::Post.new(uri)
          when 'PATCH' then Net::HTTP::Patch.new(uri)
          when 'DELETE' then Net::HTTP::Delete.new(uri)
          else abort "Unsupported method: #{method}"
          end
request['Authorization'] = "Bearer #{token}"
if payload
  request['Content-Type'] = 'application/json'
  request.body = payload
end
response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 60) { |http| http.request(request) }
puts response.body
abort "App Store Connect API failed: #{response.code}" unless response.is_a?(Net::HTTPSuccess)
