module Fcgi
  class Request
    property records = [] of Records::Record
    property request_id = 0_u32, method = "GET", version = "HTTP/1.1", resource = ""
    property headers : HTTP::Headers, query_string = "", body = ""

    def initialize(client : IO)
      @headers = HTTP::Headers.new
      begin_records(client)
      params_records(client)
      stdin_records(client)
    end

    def to_request
      request = HTTP::Request.new(@method, @resource, @headers, @body, @version)
      request.query = @query_string
      request.body = @body
      request
    end

    private def begin_records(client : IO)
      record = Records::Record.from_io(client)
      @records << record
      @request_id = record.request_id
    end

    private def params_records(client : IO)
      until_empty(client) do |generic|
        if record = generic.as?(Records::Params)
          @method = record.params["REQUEST_METHOD"]? || "GET"
          @resource = record.params["PATH_INFO"]? || "/"
          @query_string = record.params["QUERY_STRING"]? || ""
          parse_headers(record.params)
          @version = record.params["SERVER_PROTOCOL"]? || "HTTP/1.1"
        end
      end
    end

    private def parse_headers(params)
      params.each do |key, val|
        next if val.nil?
        if key.starts_with?("HTTP_")
          header_key = key[5..].gsub('_', '-').downcase
          @headers.add(header_key, val)
        elsif key == "CONTENT_TYPE" || key == "CONTENT_LENGTH"
          header_key = key.gsub('_', '-').downcase
          @headers.add(header_key, val)
        end
      end
    end

    private def stdin_records(client : IO)
      until_empty(client) do |generic|
        if record = generic.as?(Records::Stdin)
          @body += record.body
        end
      end
    end

    private def until_empty(client : IO, &block)
      loop do
        record = Records::Record.from_io(client)
        @records << record
        break if record.content_length == 0_u32
        yield(record)
      end
    end
  end
end
