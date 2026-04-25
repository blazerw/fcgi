module Fcgi
  # FCGI constants
  FCGI_VERSION            = 1_u32

  #
  # Values for type component of FCGI_Header
  #
  FCGI_BEGIN_REQUEST      = 1_u32
  FCGI_ABORT_REQUEST      = 2_u32
  FCGI_END_REQUEST        = 3_u32
  FCGI_PARAMS             = 4_u32
  FCGI_STDIN              = 5_u32
  FCGI_STDOUT             = 6_u32
  FCGI_STDERR             = 7_u32
  FCGI_DATA               = 8_u32
  FCGI_GET_VALUES         = 9_u32
  FCGI_GET_VALUES_RESULT  = 10_u32
  FCGI_UNKNOWN_TYPE       = 11_u32
  FCGI_MAXTYPE            = FCGI_UNKNOWN_TYPE

  #
  # Mask for flags component of FCGI_BeginRequestBody
  #
  FCGI_KEEP_CONN          = 1

  #
  # Listening socket file number
  #
  FCGI_LISTENSOCK_FILENO  = 0

  #
  # Values for protocolStatus component of FCGI_EndRequestBody
  #
  FCGI_REQUEST_COMPLETE = 0_u8
  FCGI_CANT_MPX_CONN    = 1_u8
  FCGI_OVERLOADED       = 2_u8
  FCGI_UNKNOWN_ROLE     = 3_u8
end
