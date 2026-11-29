# HTTP/Redirect.rb
# HTTP::Redirect

module HTTP
  module Redirect
    CODES = %w{301 302 303 307 308}.freeze
    CREDENTIAL_HEADERS = %w{authorization cookie}.freeze
    MAX = 20
  end

  REDIRECT = Redirect # Deprecated alias for Redirect; to be removed in 2.0.0.
  deprecate_constant :REDIRECT

  class TooManyRedirects < StandardError
    attr_reader :response

    def initialize(response)
      @response = response
      super("Too many redirects: #{response.code} from #{response.uri} to #{response['location']}")
    end
  end

  module_function

  def redirect?(response)
    Redirect::CODES.include?(response.code) && !response['location'].to_s.empty?
  end

  def redirect_method(code, request_method)
    case code
    when '303'
      request_method == :head ? :head : :get
    when '301', '302'
      request_method == :post ? :get : request_method
    else
      request_method
    end
  end

  def same_origin?(a, b)
    [a.scheme, a.host, a.port] == [b.scheme, b.host, b.port]
  end

  def redirect_headers(headers, from_uri, to_uri, drop_content_type: false)
    headers.reject do |k, v|
      (drop_content_type && k.downcase == 'content-type') ||
        (!same_origin?(from_uri, to_uri) && Redirect::CREDENTIAL_HEADERS.include?(k.downcase))
    end
  end

  def body_headers(headers, request_object)
    return headers unless request_object['content-type']
    return headers if headers.any?{|k, v| k.downcase == 'content-type'}
    headers.merge('Content-Type' => request_object['content-type'])
  end

  def redirect_options(options, from_uri, to_uri, max_redirects)
    options = options.merge(max_redirects: max_redirects - 1)
    return options if same_origin?(from_uri, to_uri)
    options.reject{|k, v| %i{username password}.include?(k)}
  end

  def response_uri(uri)
    uri = uri.dup
    uri.user = nil if uri.user
    uri
  end
end
