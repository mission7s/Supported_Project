{$MINENUMSIZE 4}

unit UnitProfileConsts;

interface

uses SysUtils, Windows, XMLDoc, XMLIntf, ActiveX, WMUtils, WMProfileUtils, DirectShow9;

resourcestring
  IDS_Enter_Profile_Name      = 'Enter profile name.';
  IDS_No_Stream               = 'Stream must be least at one.';
  IDS_MP3_No_Audio_Stream     = 'MP3 is least at one audio stream.';

  IDQ_Overwrite_Profile       = 'This profile aleady exist. Are you sure overwrite the profile?';
  IDQ_Delete_Profile          = 'Are you sure you want to delete the profile?';

  IDS_Launch_WiseMedia        = 'This application allows usage of WiseMedia product. To use the program interactively, launch WiseMedia application directly.';

type
  // Enumeration of the media format
  TFormatType = (
    FT_AVI,                   // Audio Video Interleaving
    FT_WMV,                   // Windows Media //Video
//    FT_WMA,                   // Windows Media Audio
    FT_MP4,                   // MPEG-4
    FT_MPG,                   // MPEG
    FT_FLV,                   // Adobe Flash Video
    FT_MOV,                   // Quick Time Movie
    FT_MP3,                   // MPEG-1 Layer3 Audio
	  FT_Unknown = 255
    );
  TFormatTypes = set of TFormatType;

  TCodecType = (
	  CT_Unknown = -1,
    CT_COMP,
    CT_SW,
    CT_DMO
    );

  TResizeMethod = (
	  RT_Unknown = -1,
    RT_STRETCH,
    RT_INSCRIBE,
    RT_CIRCUMSCRIBE
    );

  TResizeAlgorithm = (
	  RA_Unknown = -1,
    RA_LANCZOS,
    RA_BICUBIC,
    RA_BILINEAR
    );

  TCodecInfo = record
    CodecType: TCodecType;
    Name: array [0..255] of Char;
    Filter: IBaseFilter;
    case TCodecType of
      CT_COMP: (
        Fourcc: Cardinal;
        );
      CT_SW: (
        CLSID: TGUID;
        );
      CT_DMO: (
        CodecIndex: Cardinal;
        );
  end;
  PCodecInfo = ^TCodecInfo;

  TResizeInfo = record
    UseCut: Boolean;
    UseResize: Boolean;
    Method: TResizeMethod;
    Algorithm: TResizeAlgorithm;
  end;

  TVideoInfo = record
    CodecInfo: TCodecInfo;
    Width: Cardinal;
    Height: Cardinal;
    ResizeInfo: TResizeInfo;
    FrameRate: Double;
    Bitrate: Cardinal;
    AdvancedLen: Cardinal;
    AdvancedData: Pointer;
  end;

  TAudioInfo = record
    CodecInfo: TCodecInfo;
    SampleRate: Cardinal;
    Channels: Cardinal;
    Bits: Byte;
    Bitrate: Cardinal;
    AdvancedLen: Cardinal;
    AdvancedData: Pointer;
  end;

  TProfile = record
    FileName: array[0..255] of Char;
    Name: array[0..255] of Char;
    Description: array[0..255] of Char;
    Comment: array[0..255] of Char;
    SystemProfile: Boolean;
    FormatType: TFormatType;
    HasVideo: Boolean;
    HasAudio: Boolean;
    VideoInfo: TVideoInfo;
    AudioInfo: TAudioInfo;
  end;
  PProfile = ^TProfile;

  TSizeType = (
    ST_Unknown = -1,
    ST_Current,
    ST_4X3,
    ST_160X120,
    ST_240X180,
    ST_320X240,
    ST_384X288,
    ST_480X360,
    ST_640X480,
    ST_768X576,
    ST_4X3CCIR,
    ST_720X480,
    ST_720X576,
    ST_16X9,
    ST_320X180,
    ST_640X260,
    ST_960X540,
    ST_1280X720,
    ST_1920X1080,
    ST_Custom
    );

  TSizeFormat = record
    SizeType: TSizeType;
    Width: Integer;
    Height: Integer;
  end;

{  TSizeFormat = record
    SizeType: TSizeType;
    Width: Integer;
    Height: Integer;
  end; }

  TWMVideoAdvanced = record
    CodingMethod: TCodingMethod;
    Quality: Cardinal;
    MaxBitrate: Cardinal;
    MaxBufferWindow: Cardinal;
    DecoderComplexity: TDecoderComplexityType;
    KeyframeEvery: Cardinal;
    BufferWindow: Cardinal;
    FrameType: TFrameType;
    PixelAspectRatio: TPixelAspectRatio;
  end;
  PWMVideoAdvanced = ^TWMVideoAdvanced;

  TWMAudioAdvanced = record
    CodingMethod: TCodingMethod;
    FormatIndex: Cardinal;
    Quality: Cardinal;
    MaxBitrate: Cardinal;
    MaxBufferWindow: Cardinal;
    BufferWindow: Cardinal;
  end;
  PWMAudioAdvanced = ^TWMAudioAdvanced;

  TProfileInfo = record
    SupportFormats: array[FT_AVI..FT_MP3] of Boolean;
    ProfilePath: array[0..255] of Char;
    SelectedFormat: TFormatType;
    SelectedProfile: array[0..255] of Char;
    Modified: Boolean;
  end;
  PProfileInfo = ^TProfileInfo;

const
  ProfileExt = 'wep';
  CustomProfileName = 'Custom.wep';

  FormatNames: array [FT_AVI..FT_MP3] of String =
    (
      'Audio Video Interleaving',
//      'Windows Media Video',
      'Windows Media',
//      'Windows Media Audio',
      'MPEG-4',
      'MPEG',
      'Adobe Flash Video',
      'Quick Time Movie',
      'MPEG-1 Layer3 Audio'
    );

  FormatTypeNames: array [FT_AVI..FT_MP3] of String =
    (
      'AVI',
      'WMV',
//      'WMA',
      'MPEG-4',
      'MPEG',
      'FLV',
      'MOV',
      'MP3'
    );

  FormatPaths: array [FT_AVI..FT_MP3] of String =
    (
      'AVI\',
      'WMV\',
//      'WMA\',
      'MP4\',
      'MPG\',
      'FLV\',
      'MOV\',
      'MP3\'
    );

  FormatExts: array [FT_AVI..FT_MP3] of String =
    (
      '.avi',
      '.wmv',
//      '.wma',
      '.mp4',
      '.mpg',
      '.mpeg',
      '.mov',
      '.mp3'
    );

  CodecTypeNames: array [CT_COMP..CT_DMO] of String =
    (
      'COMP',
      'SW',
      'DMO'
    );

  SizeTypeNames: array [ST_Current..ST_Custom] of String = (
    'Current',
    '-4:3',
    '160 x 120', '240 x 180', '320 x 240', '384 x 288', '480 x 360', '640 x 480', '768 x 576',
    '-4:3 CCIR',
    '720 x 480', '720 x 576',
    '-16:9',
    '320 x 180', '640 x 360', '960 x 540', '1280 x 720', '1920 x 1080',
    'Custom');

  SizeFormats: array [ST_Current..ST_Custom] of TSizeFormat = (
    (SizeType: ST_Current; Width: 0; Height: 0),
    (SizeType: ST_4X3; Width: 0; Height: 0),
    (SizeType: ST_160X120; Width: 160; Height: 120),
    (SizeType: ST_240X180; Width: 240; Height: 180),
    (SizeType: ST_320X240; Width: 320; Height: 240),
    (SizeType: ST_384X288; Width: 384; Height: 288),
    (SizeType: ST_480X360; Width: 480; Height: 360),
    (SizeType: ST_640X480; Width: 640; Height: 480),
    (SizeType: ST_768X576; Width: 768; Height: 576),
    (SizeType: ST_4X3CCIR; Width: 0; Height: 0),
    (SizeType: ST_720X480; Width: 720; Height: 480),
    (SizeType: ST_720X576; Width: 720; Height: 576),
    (SizeType: ST_16X9; Width: 0; Height: 0),
    (SizeType: ST_320X180; Width: 320; Height: 180),
    (SizeType: ST_640X260; Width: 640; Height: 360),
    (SizeType: ST_960X540; Width: 960; Height: 540),
    (SizeType: ST_1280X720; Width: 1280; Height: 720),
    (SizeType: ST_1920X1080; Width: 1920; Height: 1080),
    (SizeType: ST_Custom; Width: 0; Height: 0));

  ResizeTypeNames: array [RT_STRETCH..RT_CIRCUMSCRIBE] of String = (
    'Stretch',
    'Inscribe',
    'Circumscribe');

  ResizeAlgorith: array [RA_LANCZOS..RA_BILINEAR] of String = (
    'Lanczos',
    'Bicubic',
    'Bilinear');

  Rates: array [0..15] of Cardinal = (0, 500, 600, 7500, 1000, 1200, 1500, 2000, 2398, 2400, 2500, 2997, 3000, 5000, 5994, 6000);
  RateNames: array [0..15] of String = ('Current', '5', '6', '7.5', '10', '12', '15', '20', '23.98', '24', '25', '29.97', '30', '50', '59.94', '60');

  VideoBitrates: array [0..10] of Cardinal = (100, 300, 500, 700, 1000, 2000, 5000, 10000, 12000, 15000, 20000);
  VideoMaxBitRates: array [0..12] of Cardinal = (100, 300, 500, 700, 1000, 2000, 5000,
                                             10000, 12000, 15000, 20000, 40000, 60000);

  AudioMaxBitRates: array [0..8] of Cardinal = (32, 48, 64, 96, 128, 192, 256, 384, 768);

  SampleRates: array [0..10] of Cardinal = (8000, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 88200, 96000);
  SampleRateNames: array [0..10] of String = ('8000', '11025', '12000', '16000', '22050', '24000', '32000', '44100', '48000', '88200', '96000');

  Channels: array [0..3] of Cardinal = (1, 2, 5, 7);
  ChannelNames: array [0..3] of String = ('Mono', 'Stereo', '5.1 Channel', '7.1 Channel');

  AudioBitrates: array [0..16] of Cardinal = (16, 32, 48, 64, 80, 96, 112, 128, 160, 192, 224, 256, 288, 320, 440, 640, 768);

  DecoderComplexityNames: array [DT_Auto..DT_ComplexProfile] of String = ('Auto', 'Main', 'Simple', 'Complex');
  FrameTypeNames: array [FT_Progressive..FT_Inverse_Telecine_DD_Top] of String = ('Progressive',
                                                                                  'Interlaced - Bottom Field First', 'Interlaced - Top Field First',
                                                                                  'Deinterlace', 'Inverse Telecine - Auto',
                                                                                  'Inverse Telecine - AA Bottom', 'Inverse Telecine - BB Bottom', 'Inverse Telecine - BC Bottom', 'Inverse Telecine - CD Bottom', 'Inverse Telecine - DD Bottom',
                                                                                  'Inverse Telecine - AA Top', 'Inverse Telecine - BB Top', 'Inverse Telecine - BC Top', 'Inverse Telecine - CD Top', 'Inverse Telecine - DD Top');

  PixelAspectRatios: array [PAR_Square..PAR_DVCPRO_HD] of Word = ($0101, $0B0A, $2128, $0B0C, $0B10, $0102, $0304, $0203);
  PixelAspectRatioNames: array [PAR_Square..PAR_DVCPRO_HD] of String = ('Square Pixel - 1.0', 'D1/DV NTSC - 0.909', 'D1/DV NTSC Wide - 1.212',
                                                                        'D1/DV PAL - 1.09', 'D1/DV PAL Wide - 1.454',
                                                                        'Anamorphic - 2.0', 'HD Anamorphic - 1.333', 'DVC Pro HD - 1.5');

var
  SupportFormats: array [FT_AVI..FT_MP3] of Boolean = (False, True, False, False, False, False, False);
  ProfilePath: String{;//} = 'C:\USer Data\Projects\HD Kodex\WiseMedia\Transcoder\ProfileEditor\Profiles\';
  SelectedFormat: TFormatType = FT_WMV;
//  FORMATSUPPORTS: array [FT_AVI..FT_MP3] of Boolean = (True, True, True, True, True, True, True);
  SelectedProfile: String{;//} = 'Custom';

function GetCodecTypeByDisplayName(ADisplayName: String): TCodecType;
function GetFourccByDisplayName(ADisplayName: String): Cardinal;
function GetCodecIndexByFOURCC(ACompEnum: TSysDevEnum; AFourcc: Cardinal): Integer;
function GetFormatTypeByName(AFormatTypeName: String): TFormatType;
function GetCodecTypeByName(ACodecTypeName: String): TCodecType;

function GetCodecFilter(ACompEnum: TSysDevEnum; ACodecInfo: TCodecInfo): IBaseFilter;

function GetSizeType(AWidth, AHeight: Integer): TSizeType;

function GetBaseFilterByCLSID(ACLSID: TGUID): IBaseFilter;
function GetBaseFilterByFOURCC(AFOURCC: Cardinal): IBaseFilter;

function LoadFromProfile(AFileName: WideString; AProfile: PProfile): HResult;
function SaveToProfile(AFileName: WideString; AProfile: PProfile): HResult;

implementation

uses Variants;

function GetCodecTypeByDisplayName(ADisplayName: String): TCodecType;
var
  S, E: Integer;
  TempStr: String;
  CodecTypeStr: String;
begin
  Result := CT_Unknown;

  S := Pos(':', ADisplayName);
  if S > 0 then
  begin
    TempStr := Copy(ADisplayName, S + 1, Length(ADisplayName));
    E := Pos(':', TempStr);
    if E > 0 then
    begin
      CodecTypeStr := Copy(TempStr, 1, E - 1);
      if CodecTypeStr = 'cm' then Result := CT_COMP
      else if CodecTypeStr = 'sw' then Result := CT_SW
      else if CodecTypeStr = 'dmo' then Result := CT_DMO
      else Result := CT_Unknown;
    end;
  end;
end;

function GetFourccByDisplayName(ADisplayName: String): Cardinal;
var
  P: Integer;
  FourccStr: String;
begin
  Result := 0;

  P := Pos('\', ADisplayName);
  if P > 0 then
  begin
    FourccStr := Copy(ADisplayName, P + 1, Length(ADisplayName));
//    if Length(FourccStr) <> 4 then exit;
    Result := FCC(FourccStr);
  end;
end;

function GetCodecIndexByFOURCC(ACompEnum: TSysDevEnum; AFourcc: Cardinal): Integer;
var
  I, P: Integer;
  Moniker: IMoniker;
  DisplayName: PWideChar;
  Fourcc: Cardinal;
begin
  Result := -1;

  for I := 0 to ACompEnum.CountFilters - 1 do
  begin
    Moniker := ACompEnum.GetMoniker(I);
    if Moniker <> nil then
    begin
      Moniker.GetDisplayName(nil, nil, DisplayName);
//      ShowMessage(DisplayName);
      Fourcc := GetFourccByDisplayName(DisplayName);
      if Fourcc > 0 then
      begin
        if Fourcc = AFourcc then
        begin
          Result := I;
          break;
        end;
      end;
    end;
  end;
  Moniker := nil;
end;

function GetFormatTypeByName(AFormatTypeName: String): TFormatType;
var
  I: TFormatType;
begin
  Result := FT_Unknown;
  for I := FT_AVI to FT_MP3 do
  begin
    if FormatTypeNames[I] = AFormatTypeName then
    begin
      Result := I;
      break;
    end;
  end;
end;

function GetCodecTypeByName(ACodecTypeName: String): TCodecType;
var
  I: TCodecType;
begin
  Result := CT_Unknown;
  for I := CT_COMP to CT_DMO do
  begin
    if CodecTypeNames[I] = ACodecTypeName then
    begin
      Result := I;
      break;
    end;
  end;
end;

function GetCodecFilter(ACompEnum: TSysDevEnum; ACodecInfo: TCodecInfo): IBaseFilter;
var
  CodecIndex: Integer;
begin
  Result := nil;
  if ACodecInfo.CodecType = CT_COMP then
  begin
    CodecIndex := GetCodecIndexByFOURCC(ACompEnum, ACodecInfo.Fourcc);
    Result := ACompEnum.GetBaseFilter(CodecIndex);
  end
  else
  begin
    CoCreateInstance(ACodecInfo.CLSID, nil, CLSCTX_INPROC, IID_IBaseFilter, Result);
  end;
end;

function GetSizeType(AWidth, AHeight: Integer): TSizeType;
var
  I: TSizeType;
begin
  Result := ST_Custom;

  for I := ST_Current to ST_Custom do
  begin
    if (SizeFormats[I].Width = AWidth) and
       (SizeFormats[I].Height = AHeight) then
    begin
      Result := SizeFormats[I].SizeType;
      exit;
    end;
  end;
end;

function GetBaseFilterByCLSID(ACLSID: TGUID): IBaseFilter;
begin
  CoCreateInstance(ACLSID, nil, CLSCTX_INPROC, IID_IBaseFilter, Result);
end;

function GetBaseFilterByFOURCC(AFOURCC: Cardinal): IBaseFilter;
var
  I, J: Integer;
  SysDevEnum: TSysDevEnum;
begin
  Result := nil;
  SysDevEnum := TSysDevEnum.Create;

  J := -1;
  for I := 0 to SysDevEnum.CountCategories - 1 do
  begin
    if (IsEqualGUID(SysDevEnum.Categories[I].CLSID, CLSID_VideoCompressorCategory)) or
       (IsEqualGUID(SysDevEnum.Categories[I].CLSID, CLSID_AudioCompressorCategory)) then
    begin
    SysDevEnum.SelectIndexCategory(I);
    J := GetCodecIndexByFOURCC(SysDevEnum, AFOURCC);
    if J > 0 then
    begin
      Result := SysDevEnum.GetBaseFilter(J);
      break;
    end;
    end;
  end;

  SysDevEnum.Free;
end;

function LoadFromProfile(AFileName: WideString; AProfile: PProfile): HResult;
var
  XMLDoc: IXMLDocument;
  RootNode, FormatNode, VideoNode, AudioNode, SettingNode, StandardSettingNode, AdvancedSettingNode: IXMLNode;
  ProfileName: WideString;
begin
//  ShowMEssage(AFileName);
  Result := E_FAIL;
  if AProfile = nil then exit;

  FillChar(AProfile^, SizeOf(TProfile), #0);
  StrPCopy(AProfile^.FileName, AFileName);
  XMLDoc := TXMLDocument.Create(nil);
  try
    XMLDoc.LoadFromFile(AFileName);
    XMLDoc.Active := True;

    RootNode := XMLDoc.ChildNodes.FindNode('Profile');
    if RootNode <> nil then
    begin
      StrPCopy(AProfile^.Name, RootNode.Attributes['Name']);
      StrPCopy(AProfile^.Description, RootNode.Attributes['Description']);
      StrPCopy(AProfile^.Comment, RootNode.Attributes['Comment']);
      AProfile^.SystemProfile := RootNode.Attributes['System'];
//      ShowMessage(AProfile^.Name);

      FormatNode := RootNode.ChildNodes.FindNode('Format');
      if FormatNode <> nil then
      begin
        AProfile^.FormatType := GetFormatTypeByName(FormatNode.Attributes['Type']);

        // Video Info
        VideoNode := FormatNode.ChildNodes.FindNode('VideoInfo');
        if VideoNode <> nil then
        begin
          AProfile^.HasVideo := VideoNode.ChildValues['Use'];

          SettingNode := VideoNode.ChildNodes.FindNode('Setting');
          if SettingNode <> nil then
          begin
            // Standard Setting
            FillChar(AProfile^.VideoInfo, SizeOf(TVideoInfo), #0);
            StandardSettingNode := SettingNode.ChildNodes.FindNode('StandardSetting');
            if StandardSettingNode <> nil then
            begin
              with AProfile^.VideoInfo do
              begin
                CodecInfo.CodecType := GetCodecTypeByName(StandardSettingNode.ChildNodes['Codec'].Attributes['Type']);
                if not VarIsNull(StandardSettingNode.ChildValues['CodecName']) then
                begin
                  StrPCopy(CodecInfo.Name, StandardSettingNode.ChildValues['CodecName']);
                  case CodecInfo.CodecType of
                    CT_COMP: CodecInfo.Fourcc := FCC(StandardSettingNode.ChildValues['Codec']);
                    CT_SW: CodecInfo.CLSID := StringToGUID(StandardSettingNode.ChildValues['Codec']);
                    CT_DMO: CodecInfo.CodecIndex := StrToInt(StandardSettingNode.ChildValues['Codec']);
                  end;

                  case CodecInfo.CodecType of
                    CT_COMP: CodecInfo.Filter := GetBaseFilterByFOURCC(CodecInfo.Fourcc);
                    CT_SW: CodecInfo.Filter := GetBaseFilterByCLSID(CodecInfo.CLSID);
                    CT_DMO: CodecInfo.Filter := nil;
                  end;
                end;

                if StandardSettingNode.ChildNodes.FindNode('Width') <> nil then
                  Width := StandardSettingNode.ChildValues['Width'];

                if StandardSettingNode.ChildNodes.FindNode('Height') <> nil then
                  Height := StandardSettingNode.ChildValues['Height'];

                with ResizeInfo do
                begin
                  if StandardSettingNode.ChildNodes.FindNode('UseCut') <> nil then
                    UseCut    := StandardSettingNode.ChildValues['UseCut'];

                  if StandardSettingNode.ChildNodes.FindNode('UseResize') <> nil then
                    UseResize := StandardSettingNode.ChildValues['UseResize'];

                  if StandardSettingNode.ChildNodes.FindNode('ResizeMethod') <> nil then
                    Method    := StandardSettingNode.ChildValues['ResizeMethod'];

                  if StandardSettingNode.ChildNodes.FindNode('ResizeAlgorithm') <> nil then
                    Algorithm := StandardSettingNode.ChildValues['ResizeAlgorithm'];
                end;

                if StandardSettingNode.ChildNodes.FindNode('FrameRate') <> nil then
                  FrameRate := StandardSettingNode.ChildValues['FrameRate'];

                if StandardSettingNode.ChildNodes.FindNode('Bitrate') <> nil then
                  Bitrate := StandardSettingNode.ChildValues['Bitrate'];
              end;
            end;
            
            // Advanced Setting
            if AProfile^.FormatType = FT_WMV then
            begin
              // Advanced property
              AProfile^.VideoInfo.AdvancedData := New(PWMVideoAdvanced);
              AProfile^.VideoInfo.AdvancedLen  := SizeOf(TWMVideoAdvanced);
              FillChar(AProfile^.VideoInfo.AdvancedData^, SizeOf(TWMVideoAdvanced), #0);

              AdvancedSettingNode := SettingNode.ChildNodes.FindNode('AdvancedSetting');
              if AdvancedSettingNode <> nil then
              begin
                if AdvancedSettingNode.HasChildNodes then
                begin
                  with PWMVideoAdvanced(AProfile^.VideoInfo.AdvancedData)^ do
                  begin
                    if AdvancedSettingNode.ChildNodes.FindNode('CodingMethod') <> nil then
                      CodingMethod      := AdvancedSettingNode.ChildValues['CodingMethod'];

                    if AdvancedSettingNode.ChildNodes.FindNode('Quality') <> nil then
                      Quality           := AdvancedSettingNode.ChildValues['Quality'];

                    if AdvancedSettingNode.ChildNodes.FindNode('MaxBitrate') <> nil then
                      MaxBitrate        := AdvancedSettingNode.ChildValues['MaxBitrate'];

                    if AdvancedSettingNode.ChildNodes.FindNode('MaxBufferWindow') <> nil then
                      MaxBufferWindow   := AdvancedSettingNode.ChildValues['MaxBufferWindow'];

                    if AdvancedSettingNode.ChildNodes.FindNode('DecoderComplexity') <> nil then
                      DecoderComplexity := AdvancedSettingNode.ChildValues['DecoderComplexity'];

                    if AdvancedSettingNode.ChildNodes.FindNode('KeyframeEvery') <> nil then
                      KeyframeEvery     := AdvancedSettingNode.ChildValues['KeyframeEvery'];

                    if AdvancedSettingNode.ChildNodes.FindNode('BufferWindow') <> nil then
                      BufferWindow      := AdvancedSettingNode.ChildValues['BufferWindow'];

                    if AdvancedSettingNode.ChildNodes.FindNode('FrameType') <> nil then
                      FrameType         := AdvancedSettingNode.ChildValues['FrameType'];

                    if AdvancedSettingNode.ChildNodes.FindNode('PixelAspectRatio') <> nil then
                      PixelAspectRatio  := AdvancedSettingNode.ChildValues['PixelAspectRatio'];
                  end;
                end;
              end;
            end;
          end;

          VideoNode := nil;
        end
        else
          AProfile^.HasVideo := False;

        // Audio Info
        AudioNode := FormatNode.ChildNodes.FindNode('AudioInfo');
        if AudioNode <> nil then
        begin
          AProfile^.HasAudio := AudioNode.ChildValues['Use'];
          SettingNode := AudioNode.ChildNodes.FindNode('Setting');
          if SettingNode <> nil then
          begin
            // Standard Setting
            FillChar(AProfile^.AudioInfo, SizeOf(TAudioInfo), #0);
            StandardSettingNode := SettingNode.ChildNodes.FindNode('StandardSetting');
            if StandardSettingNode <> nil then
            begin
              with AProfile^.AudioInfo do
              begin
                CodecInfo.CodecType := GetCodecTypeByName(StandardSettingNode.ChildNodes['Codec'].Attributes['Type']);
                if not VarIsNull(StandardSettingNode.ChildValues['CodecName']) then
                begin
                  StrPCopy(CodecInfo.Name, StandardSettingNode.ChildValues['CodecName']);
                  case CodecInfo.CodecType of
                    CT_COMP: CodecInfo.Fourcc := FCC(StandardSettingNode.ChildValues['Codec']);
                    CT_SW: CodecInfo.CLSID := StringToGUID(StandardSettingNode.ChildValues['Codec']);
                    CT_DMO: CodecInfo.CodecIndex := StrToInt(StandardSettingNode.ChildValues['Codec']);
                  end;

                  case CodecInfo.CodecType of
                    CT_COMP: CodecInfo.Filter := GetBaseFilterByFOURCC(CodecInfo.Fourcc);
                    CT_SW: CodecInfo.Filter := GetBaseFilterByCLSID(CodecInfo.CLSID);
                    CT_DMO: CodecInfo.Filter := nil;
                  end;
                end;

                if StandardSettingNode.ChildNodes.FindNode('SampleRate') <> nil then
                  SampleRate := StandardSettingNode.ChildValues['SampleRate'];

                if StandardSettingNode.ChildNodes.FindNode('Channels') <> nil then
                  Channels := StandardSettingNode.ChildValues['Channels'];

                if StandardSettingNode.ChildNodes.FindNode('Bits') <> nil then
                  Bits := StandardSettingNode.ChildValues['Bits'];

                if StandardSettingNode.ChildNodes.FindNode('Bitrate') <> nil then
                  Bitrate := StandardSettingNode.ChildValues['Bitrate'];
              end;
            end;
            
            // Advanced Setting
            if AProfile^.FormatType = FT_WMV then
            begin
              // Advanced property
              AProfile^.AudioInfo.AdvancedData := New(PWMAudioAdvanced);
              AProfile^.AudioInfo.AdvancedLen  := SizeOf(TWMAudioAdvanced);
              FillChar(AProfile^.AudioInfo.AdvancedData^, SizeOf(TWMAudioAdvanced), #0);

              AdvancedSettingNode := SettingNode.ChildNodes.FindNode('AdvancedSetting');
              if AdvancedSettingNode <> nil then
              begin
                if AdvancedSettingNode.HasChildNodes then
                begin
                  with PWMAudioAdvanced(AProfile^.AudioInfo.AdvancedData)^ do
                  begin
                    if AdvancedSettingNode.ChildNodes.FindNode('CodingMethod') <> nil then
                      CodingMethod      := AdvancedSettingNode.ChildValues['CodingMethod'];

                    if AdvancedSettingNode.ChildNodes.FindNode('FormatIndex') <> nil then
                      FormatIndex       := AdvancedSettingNode.ChildValues['FormatIndex'];

                    if AdvancedSettingNode.ChildNodes.FindNode('Quality') <> nil then
                      Quality           := AdvancedSettingNode.ChildValues['Quality'];

                    if AdvancedSettingNode.ChildNodes.FindNode('MaxBitrate') <> nil then
                      MaxBitrate        := AdvancedSettingNode.ChildValues['MaxBitrate'];

                    if AdvancedSettingNode.ChildNodes.FindNode('MaxBufferWindow') <> nil then
                      MaxBufferWindow   := AdvancedSettingNode.ChildValues['MaxBufferWindow'];

                    if AdvancedSettingNode.ChildNodes.FindNode('BufferWindow') <> nil then
                      BufferWindow      := AdvancedSettingNode.ChildValues['BufferWindow'];
                  end;
                end;
              end;
            end;
          end;

          AudioNode := nil;
        end
        else
          AProfile^.HasAudio := False;
      end;
    end;
    XMLDoc.Active := False;
  finally
    XMLDoc := nil;
  end;
  Result := S_OK;
end;

function SaveToProfile(AFileName: WideString; AProfile: PProfile): HResult;
var
  XMLDoc: IXMLDocument;
  RootNode, FormatNode, VideoNode, AudioNode, SettingNode, StandardSettingNode, AdvancedSettingNode: IXMLNode;
  ProfileName: WideString;
begin
  Result := E_FAIL;
  if AProfile = nil then exit;
  
  XMLDoc := TXMLDocument.Create(nil);
  try
    XMLDoc.Active := True;
    XMLDoc.Version := '1.0';
    XMLDoc.Encoding := 'UTF-8';
    XMLDoc.StandAlone := 'no';//외부 DTD문서를 참고해야 할때 yes
    XMLDoc.Options := XMLDoc.Options + [doNodeAutoIndent];

    RootNode := XMLDoc.AddChild('Profile');
    RootNode.Attributes['Name'] := String(AProfile^.Name);
    RootNode.Attributes['Description'] := String(AProfile^.Description);
    RootNode.Attributes['Comment'] := String(AProfile^.Comment);
    RootNode.Attributes['System'] := AProfile^.SystemProfile;

    FormatNode := RootNode.AddChild('Format');
    FormatNode.Attributes['Type'] := FormatTypeNames[AProfile^.FormatType];

    // Video Info
//    if AProfile^.HasVideo then
    begin
      VideoNode := FormatNode.AddChild('VideoInfo');
      VideoNode.AddChild('Use').NodeValue := AProfile^.HasVideo;
      SettingNode := VideoNode.AddChild('Setting');
      StandardSettingNode := SettingNode.AddChild('StandardSetting');
      with AProfile^.VideoInfo do
      begin
        with StandardSettingNode.AddChild('Codec') do
        begin
          Attributes['Type'] := CodecTypeNames[CodecInfo.CodecType];
          if (CodecInfo.Name <> '') then
          begin
            case CodecInfo.CodecType of
              CT_COMP: NodeValue := GetFOURCC(CodecInfo.Fourcc);
              CT_SW: NodeValue := GUIDToString(CodecInfo.CLSID);
              CT_DMO: NodeValue := Format('%d', [CodecInfo.CodecIndex]);
            end;
          end
          else NodeValue := Null;
        end;

        StandardSettingNode.AddChild('CodecName').NodeValue       := String(CodecInfo.Name);
        StandardSettingNode.AddChild('Width').NodeValue           := Width;
        StandardSettingNode.AddChild('Height').NodeValue          := Height;
        StandardSettingNode.AddChild('UseCut').NodeValue          := ResizeInfo.UseCut;
        StandardSettingNode.AddChild('UseResize').NodeValue       := ResizeInfo.UseResize;
        StandardSettingNode.AddChild('ResizeMethod').NodeValue    := ResizeInfo.Method;
        StandardSettingNode.AddChild('ResizeAlgorithm').NodeValue := ResizeInfo.Algorithm;
        StandardSettingNode.AddChild('FrameRate').NodeValue       := FrameRate;
        StandardSettingNode.AddChild('Bitrate').NodeValue         := Bitrate;
      end;

      if AProfile^.VideoInfo.AdvancedData <> nil then
      begin
        // Advanced property
        AdvancedSettingNode := SettingNode.AddChild('AdvancedSetting');
        if AProfile^.FormatType = FT_WMV then
        begin
          with PWMVideoAdvanced(AProfile^.VideoInfo.AdvancedData)^ do
          begin
            AdvancedSettingNode.AddChild('CodingMethod').NodeValue       := Format('%d', [Integer(CodingMethod)]);
            AdvancedSettingNode.AddChild('Quality').NodeValue            := Quality;
            AdvancedSettingNode.AddChild('MaxBitrate').NodeValue         := MaxBitrate;
            AdvancedSettingNode.AddChild('MaxBufferWindow').NodeValue    := MaxBufferWindow;
            AdvancedSettingNode.AddChild('DecoderComplexity').NodeValue  := Format('%d', [Integer(DecoderComplexity)]);
            AdvancedSettingNode.AddChild('KeyframeEvery').NodeValue      := KeyframeEvery;
            AdvancedSettingNode.AddChild('BufferWindow').NodeValue       := BufferWindow;
            AdvancedSettingNode.AddChild('FrameType').NodeValue          := Format('%d', [Integer(FrameType)]);
            AdvancedSettingNode.AddChild('PixelAspectRatio').NodeValue   := Format('%d', [Integer(PixelAspectRatio)]);
          end;
        end;
      end;
    end;

    // Audio Info
//    if AProfile^.HasAudio then
    begin
      AudioNode := FormatNode.AddChild('AudioInfo');
      AudioNode.AddChild('Use').NodeValue := AProfile^.HasAudio;
      SettingNode := AudioNode.AddChild('Setting');
      StandardSettingNode := SettingNode.AddChild('StandardSetting');
      with AProfile^.AudioInfo do
      begin
        with StandardSettingNode.AddChild('Codec') do
        begin
          Attributes['Type'] := CodecTypeNames[CodecInfo.CodecType];
          if (CodecInfo.Name <> '') then
          begin
            case CodecInfo.CodecType of
              CT_COMP: NodeValue := GetFOURCC(CodecInfo.Fourcc);
              CT_SW: NodeValue := GUIDToString(CodecInfo.CLSID);
              CT_DMO: NodeValue := Format('%d', [CodecInfo.CodecIndex]);
            end;
          end
          else NodeValue := Null;
        end;

        StandardSettingNode.AddChild('CodecName').NodeValue  := String(CodecInfo.Name);
        StandardSettingNode.AddChild('SampleRate').NodeValue := SampleRate;
        StandardSettingNode.AddChild('Channels').NodeValue   := Channels;
        StandardSettingNode.AddChild('Bitrate').NodeValue    := Bitrate;
      end;

      if AProfile^.AudioInfo.AdvancedData <> nil then
      begin
        // Advanced property
        AdvancedSettingNode := SettingNode.AddChild('AdvancedSetting');
        if AProfile^.FormatType = FT_WMV then
        begin
          with PWMAudioAdvanced(AProfile^.AudioInfo.AdvancedData)^ do
          begin
            AdvancedSettingNode.AddChild('CodingMethod').NodeValue       := Format('%d', [Integer(CodingMethod)]);
            AdvancedSettingNode.AddChild('FormatIndex').NodeValue        := Format('%d', [Integer(FormatIndex)]);
            AdvancedSettingNode.AddChild('Quality').NodeValue            := Quality;
            AdvancedSettingNode.AddChild('MaxBitrate').NodeValue         := MaxBitrate;
            AdvancedSettingNode.AddChild('MaxBufferWindow').NodeValue    := MaxBufferWindow;
            AdvancedSettingNode.AddChild('BufferWindow').NodeValue       := BufferWindow;
          end;
        end;
      end;
    end;
//    ShowMessage(XMLDoc.XML.Text);
    if not DirectoryExists(ExtractFilePath(AFileName)) then ForceDirectories(ExtractFilePath(AFileName));
    XMLDoc.SaveToFile(AFileName);
    XMLDoc.Active := False;
  finally
    XMLDoc := nil;
  end;
  Result := S_OK;
end;

end.
