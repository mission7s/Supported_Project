unit CommonConsts;

interface

uses WMSerial, WMLouth;

const
  IP_LEN = 40;
  DEVICENAME_LEN = 40;

type
  TSerialControl = record
    PortNum: Word;
    PortType: TComPortType;
    PortBaudRate: TComPortBaudRate;
    PortParity: TComPortParity;
    PortDataBits: TComPortDataBits;
    PortStopBits: TComPortStopBits;
//    PortFrameDelay: Word;
  end;
  PSerialControl = ^TSerialControl;

  TSocketControl = record
    HostIP: array[0..IP_LEN] of Char;
    HostPort: Word;
  end;
  PSocketControl = ^TSocketControl;

  TDevice = record
    Name: array[0..DEVICENAME_LEN] of Char;
    ControlType: TControlType;
    case TControlType of
      ctSerial: (SerialControl: TSerialControl);
      ctSocket: (SocketControl: TSocketControl);
  end;

implementation

end.
