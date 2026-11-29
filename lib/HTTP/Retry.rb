# HTTP/Retry.rb
# HTTP::Retry

require 'net/http'
require 'socket'
require 'time'

module HTTP
  module Retry
    EXCEPTIONS = [
      Errno::ECONNREFUSED,
      Errno::ECONNRESET,
      Errno::ETIMEDOUT,
      Errno::EHOSTUNREACH,
      Errno::ENETUNREACH,
      Net::OpenTimeout,
      Net::ReadTimeout,
      SocketError,
      EOFError
    ].freeze
    STATUS_CODES = [429, 502, 503, 504].freeze
    METHODS = %i{get head options put delete trace}.freeze
    VERBS = METHODS # Deprecated alias for METHODS; to be removed in 2.0.0.
    deprecate_constant :VERBS

    def self.sleep(seconds)
      Kernel.sleep(seconds)
    end
  end

  RETRY = Retry # Deprecated alias for Retry; to be removed in 2.0.0.
  deprecate_constant :RETRY

  module_function

  def retry_config(options)
    {
      retries: options.delete(:retries) || 0,
      delay: options.delete(:retry_delay) || 1.0,
      status_codes: options.delete(:retry_status_codes) || Retry::STATUS_CODES,
      exceptions: options.delete(:retry_exceptions) || Retry::EXCEPTIONS,
      methods: [options.delete(:retry_methods), options.delete(:retry_verbs)].compact.first || Retry::METHODS
    }
  end

  def with_retries(http, request_object, config)
    attempt = 0
    loop do
      begin
        response = http.request(request_object)
        if config[:status_codes].include?(response.code.to_i) && attempt < config[:retries]
          attempt += 1
          Retry.sleep(retry_after(response) || backoff_delay(config[:delay], attempt))
          next
        end
        return response
      rescue *config[:exceptions]
        raise unless attempt < config[:retries]
        attempt += 1
        Retry.sleep(backoff_delay(config[:delay], attempt))
      end
    end
  end

  def backoff_delay(base, attempt)
    base * (2 ** (attempt - 1)) * (1 + (rand - 0.5) * 0.4)
  end

  def retry_after(response)
    header = response['Retry-After']
    return nil unless header
    if header =~ /\A\d+\z/
      header.to_i
    else
      # Malformed HTTP-date — fall through to caller's backoff.
      delta = Time.httpdate(header) - Time.now rescue nil
      delta && [delta, 0].max
    end
  end
end
