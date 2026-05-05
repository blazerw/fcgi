module Fcgi
  class Response
    property records = [] of Records::Record
    property request_id = 0_u32

    def self.from_response(io : IO, status_code : Int | HTTP::Status, request_id : UInt32)
      my_response = new(request_id)
      io.rewind if io.pos > 0
      io.gets # skip first line (if it's an HTTP response line)
      
      code = status_code.is_a?(HTTP::Status) ? status_code.value : status_code
      text = "Status: #{code}\n"
      text += io.gets_to_end || ""
      
      my_response.build(text, code.to_u32)
      my_response
    end

    def initialize(request_id : UInt32)
      @request_id = request_id
    end

    def build(text : String, status_code = 200_u32)
      max_chunk_size = 65535
      if text.bytesize <= max_chunk_size
        @records << text_record(text)
      else
        offset = 0
        while offset < text.bytesize
          chunk_size = Math.min(max_chunk_size, text.bytesize - offset)
          chunk = text.byte_slice(offset, chunk_size)
          @records << text_record(chunk)
          offset += chunk_size
        end
      end
      @records << text_record("")
      @records << end_request_record(status_code)
    end

    def send(client : IO)
      records.each do |record|
        record.to_io(client)
      end
    end

    private def text_record(text : String)
      Records::Stdout.new(FCGI_VERSION, FCGI_STDOUT, @request_id, text.bytes)
    end

    private def end_request_record(code : UInt32)
      io = IO::Memory.new(8)
      io.write_bytes(code, IO::ByteFormat::BigEndian)
      io.write_bytes(FCGI_REQUEST_COMPLETE.to_u8, IO::ByteFormat::BigEndian)
      io.write_bytes(0_u8, IO::ByteFormat::BigEndian)
      io.write_bytes(0_u8, IO::ByteFormat::BigEndian)
      io.write_bytes(0_u8, IO::ByteFormat::BigEndian)
      content_data = io.to_slice.to_a
      Records::EndRequest.new(FCGI_VERSION, FCGI_END_REQUEST, request_id, content_data)
    end
  end
end
