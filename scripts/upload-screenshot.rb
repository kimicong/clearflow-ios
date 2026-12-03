#!/usr/bin/env ruby
require 'openssl'
require 'json'
require 'base64'
require 'net/http'
require 'uri'

set_id, file_path = ARGV
abort 'Usage: upload-screenshot.rb SCREENSHOT_SET_ID FILE' unless set_id && file_path
key_id = ENV.fetch('ASC_KEY_ID')
issuer_id = ENV.fetch('ASC_ISSUER_ID')
key_path = ENV.fetch('ASC_KEY_PATH')

def b64(value)
  Base64.urlsafe_encode64(value, padding: false)
end

def jwt(key_id, issuer_id, key_path)
  now = Time.now.to_i
  header = b64({ alg: 'ES256', kid: key_id, typ: 'JWT' }.to_json)
  claims = b64({ iss: issuer_id, iat: now, exp: now + 1200, aud: 'appstoreconnect-v1' }.to_json)
  key = OpenSSL::PKey.read(File.read(key_path))
  der = key.sign(OpenSSL::Digest::SHA256.new, "#{header}.#{claims}")
  sequence = OpenSSL::ASN1.decode(der)
  r = sequence.value[0].value.to_i.to_s(16).rjust(64, '0')
  s = sequence.value[1].value.to_i.to_s(16).rjust(64, '0')
  "#{header}.#{claims}.#{b64([r + s].pack('H*'))}"
end

def api(token, method, path, payload = nil)
  uri = URI("https://api.appstoreconnect.apple.com#{path}")
  request = case method
            when 'GET' then Net::HTTP::Get.new(uri)
            when 'POST' then Net::HTTP::Post.new(uri)
            when 'PATCH' then Net::HTTP::Patch.new(uri)
            else abort "Unsupported method: #{method}"
            end
  request['Authorization'] = "Bearer #{token}"
  if payload
    request['Content-Type'] = 'application/json'
    request.body = JSON.generate(payload)
  end
  response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 120) { |http| http.request(request) }
  abort "App Store Connect API failed: #{response.code} #{response.body}" unless response.is_a?(Net::HTTPSuccess)
  JSON.parse(response.body)
end

token = jwt(key_id, issuer_id, key_path)
payload = {
  data: {
    type: 'appScreenshots',
    attributes: {
      fileName: File.basename(file_path),
      fileSize: File.size(file_path)
    },
    relationships: {
      appScreenshotSet: {
        data: { type: 'appScreenshotSets', id: set_id }
      }
    }
  }
}
created = api(token, 'POST', '/v1/appScreenshots', payload)
screenshot_id = created.dig('data', 'id')
operations = created.dig('data', 'attributes', 'uploadOperations')
abort 'No upload operation returned' if screenshot_id.nil? || operations.nil? || operations.empty?

operations.each do |operation|
  uri = URI(operation.fetch('url'))
  request = Net::HTTP::Put.new(uri.request_uri)
  operation.fetch('requestHeaders', []).each { |header| request[header.fetch('name')] = header.fetch('value') }
  request.body = File.binread(file_path)
  response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 120) { |http| http.request(request) }
  abort "Binary upload failed: #{response.code} #{response.body}" unless response.is_a?(Net::HTTPSuccess)
end

completed = api(token, 'PATCH', "/v1/appScreenshots/#{screenshot_id}", {
  data: {
    type: 'appScreenshots',
    id: screenshot_id,
    attributes: { uploaded: true }
  }
})
puts JSON.pretty_generate(completed)
