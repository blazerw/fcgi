require "./spec_helper"
require "http"

def build_record(type : UInt8, request_id : UInt16, content : Array(UInt8))
  io = IO::Memory.new
  io.write_byte(1_u8) # version
  io.write_byte(type)
  io.write_bytes(request_id, IO::ByteFormat::BigEndian)
  io.write_bytes(content.size.to_u16, IO::ByteFormat::BigEndian)
  io.write_byte(0_u8) # padding
  io.write_byte(0_u8) # reserved
  content.each { |b| io.write_byte(b) }
  io.to_slice
end

def build_begin_request(request_id : UInt16)
  content = [0_u8, 1_u8, 1_u8, 0_u8, 0_u8, 0_u8, 0_u8, 0_u8] # RESPONDER, KEEP_CONN
  build_record(1_u8, request_id, content)
end

def build_params(request_id : UInt16, params : Hash(String, String))
  content = [] of UInt8
  params.each do |k, v|
    [k, v].each do |s|
      if s.size < 128
        content << s.size.to_u8
      else
        # 4-byte length not implemented in this helper for simplicity
        raise "String too long for helper"
      end
    end
    content.concat(k.bytes)
    content.concat(v.bytes)
  end
  build_record(4_u8, request_id, content)
end

def build_empty_params(request_id : UInt16)
  build_record(4_u8, request_id, [] of UInt8)
end

def build_stdin(request_id : UInt16, data : String)
  build_record(5_u8, request_id, data.bytes.to_a)
end

def build_empty_stdin(request_id : UInt16)
  build_record(5_u8, request_id, [] of UInt8)
end

describe Fcgi do
  it "parses a basic request" do
    io = IO::Memory.new
    request_id = 1_u16
    io.write(build_begin_request(request_id))
    io.write(build_params(request_id, {
      "REQUEST_METHOD" => "POST",
      "PATH_INFO"      => "/test",
      "QUERY_STRING"   => "a=b",
      "HTTP_HOST"      => "localhost",
      "CONTENT_TYPE"   => "application/json",
    }))
    io.write(build_empty_params(request_id))
    io.write(build_stdin(request_id, "{\"hello\":\"world\"}"))
    io.write(build_empty_stdin(request_id))
    io.rewind

    request = Fcgi::Request.new(io)
    request.request_id.should eq(1)
    request.method.should eq("POST")
    request.resource.should eq("/test")
    request.query_string.should eq("a=b")
    request.headers["host"].should eq("localhost")
    request.headers["content-type"].should eq("application/json")
    request.body.should eq("{\"hello\":\"world\"}")

    http_req = request.to_request
    http_req.method.should eq("POST")
    http_req.path.should eq("/test")
    http_req.query.should eq("a=b")
    http_req.body.try(&.gets_to_end).should eq("{\"hello\":\"world\"}")
  end

  it "generates a response" do
    request_id = 123_u32
    body = "Hello from FastCGI"
    
    response_io = IO::Memory.new
    response_io.puts "HTTP/1.1 200 OK"
    response_io.puts "Content-Type: text/plain"
    response_io.puts ""
    response_io.print body
    response_io.rewind

    response = Fcgi::Response.from_response(response_io, 200_u32, request_id)
    
    client_io = IO::Memory.new
    response.send(client_io)
    client_io.rewind
    
    # Verify records in client_io
    # 1. STDOUT with "Status: 200\nContent-Type: text/plain\n\nHello from FastCGI"
    # 2. Empty STDOUT
    # 3. END_REQUEST
    
    record = Fcgi::Records::Record.from_io(client_io)
    record.record_type.should eq(Fcgi::FCGI_STDOUT)
    record.request_id.should eq(123)
    
    record2 = Fcgi::Records::Record.from_io(client_io)
    record2.record_type.should eq(Fcgi::FCGI_STDOUT)
    record2.content_length.should eq(0)
    
    record3 = Fcgi::Records::Record.from_io(client_io)
    record3.record_type.should eq(Fcgi::FCGI_END_REQUEST)
    record3.request_id.should eq(123)
  end
end
