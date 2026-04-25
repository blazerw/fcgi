require "http/request"
require "fcgi"

# Disable Regex JIT because it causes NOMEMORY error on some shared hosting environments
# This needs to be done before any Regex is compiled (e.g. by Lucky or HTTP::Cookie)
module Regex::PCRE2
  private def jit_compile : Bool
    false
  end
end

fastcgi_log = File.open("fastcgi.cr.log", "a")
STDOUT.reopen fastcgi_log
STDERR.reopen fastcgi_log
STDOUT.sync = true

STDOUT.puts "Before Startup:"
STDOUT.puts "ENV  : #{ENV.inspect}"
STDOUT.puts "RAILS_ENV : #{ENV["RAILS_ENV"]?}"
STDOUT.puts "RACK_ENV  : #{ENV.fetch("RACK_ENV", "missing")}"
STDOUT.puts "KEMAL_ENV: #{ENV.fetch("KEMAL_ENV", "missing")}"
STDOUT.puts "HOME: #{ENV.fetch("HOME", "missing")}"

ENV["DISPATCH_FCGI"] = "true"
ENV["SECRET_KEY_BASE"] = "pn+jUcIv8PTw/ZZzYpJ5txPbQP+iAvwF41iYeNsMVvI="
ENV["PORT"] = "8080"
ENV["SEND_GRID_KEY"] = "unused"
ENV["APP_DOMAIN"] = "https://lucky.1702.org"

# Basic environment
ENVIRONMENT="production"
ENV["LUCKY_ENV"] ||= ENVIRONMENT
ENV["RAILS_ENV"] ||= ENV["LUCKY_ENV"]
ENV["RACK_ENV"] ||= ENV["LUCKY_ENV"]
ENV["KEMAL_ENV"] ||= ENV["LUCKY_ENV"]
ENV["HOME"] ||= `echo ~`.strip
ENV["HOSTNAME"] ||= "lucky.1702.org"

# After env setup, or app may set it to development
require "./src/lucky2"

class AppServer
  @handler : HTTP::Handler?

  def call(context)
    handler = @handler ||= HTTP::Server.build_middleware(middleware)
    handler.call(context)
  end
end

class MyTCPServer < TCPServer
  def initialize(@fd : Int32, @family : Family, @type : Type, @protocol : Protocol, blocking = false)
    @closed = false

    self.sync = true
    unless blocking
      Socket.set_blocking(@fd, false)
    end
  end
end

app = AppServer.new

stop_me = false

srv = MyTCPServer.new(STDIN.fd, Socket::Family::INET, Socket::Type::STREAM, Socket::Protocol::RAW)

Signal::INT.trap do
  puts "INT"
  stop_me = true
  srv.close
end
Signal::TERM.trap do
  puts "TERM"
  stop_me = true
  srv.close
end

def puts_error(e)
  puts "Error: #{e.message}"
  puts e.inspect
  if e.backtrace
    puts "Backtrace\n"
    puts e.backtrace.join("\n")
  else
    puts "No backtrace!"
  end
end

until stop_me
  begin
    srv.accept do |client|

      request = Fcgi::Request.new(client)

      # put request and response in context
      response_io = IO::Memory.new(512)
      response = HTTP::Server::Response.new(response_io, request.version)

      response.version = request.version
      response.reset
      context = HTTP::Server::Context.new(request.to_request, response)
      begin
        app.call(context)
      rescue ex
        puts_error(ex)
      end

      response.output.close

      response_io.rewind

      puts "status_code:#{context.response.status_code}"
      response = Fcgi::Response.from_response(response_io, context.response.status_code.to_u32, request.request_id)

      begin
        response.send(client)
      rescue ex : Exception
        puts "Got an err: #{ex.message}"
        puts_error(ex)
      ensure
        puts "Closing..."
        client.close
        puts "Closed"
      end
    end
  rescue io : IO::Error
    puts "Outside loop IO."
    puts_error(io)
  rescue e
    puts "Outside loop."
    puts_error(e)
  ensure
    puts "dispatch.cr ensure"
  end
end
puts "Exiting!"
