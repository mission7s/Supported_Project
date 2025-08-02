unit UnitEncodeWMVThread;

interface

uses System.Classes, System.SysUtils, Winapi.Windows, Winapi.DirectShow9,
  Winapi.ActiveX, Winapi.WMF9, Vcl.Forms, Vcl.Dialogs,
  WMTools, WMUtils, WMProfileUtils, LAVFilterCLSID,
  UnitProfileConsts, UnitConsts, UnitEncodeThread;

type
  TEncodeWMVThread = class(TEncodeThread)
  private
    FASFWriter: TWMASFWriter;
    FVideoStreamNum: Integer;
    FAudioStreamNum: Integer;

    procedure BufferPassCallback(Sender: TObject; pNSSBuffer3: INSSBuffer3; pPin: IPin;
                                   prtStart, prtEnd: PReferenceTime);

    procedure DoEncode; override;
  public
    constructor Create(ATask: TDSETask); override;
    destructor Destroy; override;
  end;

implementation

constructor TEncodeWMVThread.Create(ATask: TDSETask);
var
  HR: HRESULT;

  WMProfile: IWMProfile;
  WMProfileManager: IWMProfileManager;
  WMAudioStreamConfig: IWMStreamConfig;
  WMVideoStreamConfig: IWMStreamConfig;
  WMCodecInfo3: IWMCodecInfo3;
  ProfileCount: LongWord;
  ProfileString: PWideChar;

  Interlaced: BOOL;
  Deinterlace: Cardinal;
begin
  inherited;

  if (FTaskProcess.Status <> DSEStatus_PreProcess) then exit;

  FVideoStreamNum := -1;
  FAudioStreamNum := -1;

  FASFWriter  := TWMASFWriter.Create(nil);
  FASFWriter.AutoIndex := False;

  FASFWriter.Profile.Mode := pmProfile;

  try
    HR := WMCreateProfileManager(WMProfileManager);
    if (Failed(HR)) then exit;

    HR := WMProfileManager.CreateEmptyProfile(WMT_VER_9_0, WMProfile);
    if (Failed(HR)) then exit;

    if (String(FProfile^.Name) <> '') then
    begin
      HR := WMProfile.SetName(PWideChar(WideString(FProfile^.Name)));
      if (Failed(HR)) then exit;
    end;

    if (String(FProfile^.Description) <> '') then
    begin
      HR := WMProfile.SetDescription(PWideChar(WideString(FProfile^.Description)));
      if (Failed(HR)) then exit;
    end;

    if (FProfile^.HasAudio) then
      with FProfile^.AudioInfo do
      begin
        Inc(FAudioStreamNum);

        with PWMAudioAdvanced(AdvancedData)^ do
          HR := CreateAudioStream(WMAudioStreamConfig, WMCodecInfo3, WMProfile,
                                  BufferWindow, CodecInfo.CodecIndex, FormatIndex mod VBR_OFFSET,
                                  CodingMethod, Quality, MaxBitrate, MaxBufferWindow, GetSystemDefaultLCID);
        if Failed(HR) then exit;

        HR := WMAudioStreamConfig.SetStreamNumber(FAudioStreamNum + 1);
        if Failed(HR) then exit;

        HR := WMAudioStreamConfig.SetStreamName(PWideChar(WideString(CodecInfo.Name)));
        if Failed(HR) then exit;

        WMProfile.AddStream(WMAudioStreamConfig);
        if Failed(HR) then exit;
      end;

    if (FProfile^.HasVideo) then
      with FProfile^.VideoInfo do
      begin
        FVideoStreamNum := FAudioStreamNum + 1;

{        // Current option set
        if (Width = 0) and (Height = 0) then
        begin
          Width   := FMediaProperty.BitmapInfoHeader.biWidth;
          Height  := FMediaProperty.BitmapInfoHeader.biHeight;
        end;

        if (FrameRate = 0) then
          FrameRate := FMediaProperty.FrameRate; }

        with PWMVideoAdvanced(AdvancedData)^ do
          HR := CreateVideoStream(WMVideoStreamConfig, WMCodecInfo3, WMProfile, CodecInfo.CodecIndex, Bitrate, BufferWindow, Width, Height,
                                  Quality, KeyframeEvery, DecoderComplexity, FrameRate, CodingMethod, Quality, MaxBitrate, MaxBufferWindow,
                                  FrameType, PixelAspectRatio, GetSystemDefaultLCID);
        if (Failed(HR)) then exit;

        HR := WMVideoStreamConfig.SetStreamNumber(FVideoStreamNum + 1);
        if (Failed(HR)) then exit;

        HR := WMVideoStreamConfig.SetStreamName(PWideChar(WideString(CodecInfo.Name)));
        if (Failed(HR)) then exit;

        WMProfile.AddStream(WMVideoStreamConfig);
        if (Failed(HR)) then exit;
      end;

    if (FAudioStreamNum < 0) and (FVideoStreamNum < 0) then
    begin
      SetTaskStatus(DSEStatus_Error, DSEError_NotMatchAudioVideoStream);
      exit;
    end;

    HR := WMProfileManager.SaveProfile(WMProfile, nil, ProfileCount);
    if (Failed(HR)) then exit;
//    ProfileCount := Length('C:\a1.aaa') + 1;
//    ShowMessage(IntToStr(H));

    ProfileString := GetMemory(ProfileCount * 2);
    try
      HR := WMProfileManager.SaveProfile(WMProfile, ProfileString, ProfileCount);

//      WriteProfileAsPRX('c:\aa.prx', ProfileString, ProfileCount * 2);
    finally
      FreeMem(ProfileString);
    end;

    FASFWriter.Profile.Profile := WMProfile;
    FASFWriter.MultiPass := (PWMAudioAdvanced(FProfile^.AudioInfo.AdvancedData)^.CodingMethod in [CBR_2PASS, VBR_2PASS_CONSTRAINED, VBR_2PASS_UNCONSTRAINED]) or
                            (PWMVideoAdvanced(FProfile^.VideoInfo.AdvancedData)^.CodingMethod in [CBR_2PASS, VBR_2PASS_CONSTRAINED, VBR_2PASS_UNCONSTRAINED]);

    if (FASFWriter.MultiPass) then
    begin
      FMultiPassCount := 2;
    end;
  finally
    WMProfile := nil;
    WMProfileManager := nil;
    WMAudioStreamConfig := nil;
    WMVideoStreamConfig := nil;
    WMCodecInfo3 := nil;

    if (Failed(HR)) then
    begin
      SetTaskStatus(DSEStatus_Error, DSEError_NotCreateProfileData);
    end;
  end;
  if (FTaskProcess.Status <> DSEStatus_PreProcess) then exit;

  FASFWriter.FileName    := FDstFileName;
  FASFWriter.FilterGraph := FFilterGraph;
  FFilterGraph.Active := True;

  if (FProfile^.HasVideo) and (Assigned(FASFWriter.WriterAdvanced2)) then
  begin
    try
      HR := S_OK;
      with (PWMVideoAdvanced(FProfile^.VideoInfo.AdvancedData)^) do
      begin
        case FrameType of
          FT_Interlaced_BottomFieldFirst,
          FT_Interlaced_TopFieldFirst:
            begin
              Interlaced := True;
              HR := FASFWriter.WriterAdvanced2.SetInputSetting(FVideoStreamNum, g_wszInterlacedCoding, WMT_TYPE_BOOL, PByte(@Interlaced), SizeOf(BOOL));
              FASFWriter.OnBufferPassCallback := BufferPassCallback;
            end;
          FT_Deinterlace:
            begin
              Deinterlace := WM_DM_DEINTERLACE_NORMAL;
              HR := FASFWriter.WriterAdvanced2.SetInputSetting(FVideoStreamNum, g_wszDeinterlaceMode, WMT_TYPE_DWORD, PByte(@Deinterlace), SizeOf(DWORD));
            end;
          FT_Inverse_Telecine_Auto..FT_Inverse_Telecine_DD_Top:
            begin
              Deinterlace := WM_DM_DEINTERLACE_INVERSETELECINE;
              HR := FASFWriter.WriterAdvanced2.SetInputSetting(FVideoStreamNum, g_wszDeinterlaceMode, WMT_TYPE_DWORD, PByte(@Deinterlace), SizeOf(DWORD));

              case FrameType of
                FT_Inverse_Telecine_Auto: Deinterlace := WM_DM_IT_DISABLE_COHERENT_MODE;
                FT_Inverse_Telecine_AA_Bottom: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_AA_BOTTOM;
                FT_Inverse_Telecine_BB_Bottom: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_BB_BOTTOM;
                FT_Inverse_Telecine_BC_Bottom: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_BC_BOTTOM;
                FT_Inverse_Telecine_CD_Bottom: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_CD_BOTTOM;
                FT_Inverse_Telecine_DD_Bottom: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_DD_BOTTOM;
                FT_Inverse_Telecine_AA_Top: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_AA_TOP;
                FT_Inverse_Telecine_BB_Top: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_BB_TOP;
                FT_Inverse_Telecine_BC_Top: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_BC_TOP;
                FT_Inverse_Telecine_CD_Top: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_CD_TOP;
                FT_Inverse_Telecine_DD_Top: Deinterlace := WM_DM_IT_FIRST_FRAME_IN_CLIP_IS_DD_TOP;
              end;

              HR := FASFWriter.WriterAdvanced2.SetInputSetting(FVideoStreamNum, g_wszInitialPatternForInverseTelecine, WMT_TYPE_DWORD, PByte(@Deinterlace), SizeOf(DWORD));
            end;
        end;
  {      FASFWriter.QueryInterface(IID_IWMHeaderInfo, HeaderInfo);

        X := 16;
        Y := 9;
        HR := HeaderInfo.SetAttribute(FVideoStreamNum, g_wszWMAspectRatioX, WMT_TYPE_DWORD, @X, SizeOf(DWORD));
  //    ShowMessage(IntToStr(HR));
        HR := HeaderInfo.SetAttribute(FVideoStreamNum, g_wszWMAspectRatioY, WMT_TYPE_DWORD, @Y, SizeOf(DWORD));
  //    ShowMessage(IntToStr(HR));
      HeaderInfo := nil;  }

        FASFWriter.OnBufferPassCallback := BufferPassCallback;
      end;
    finally
      if (Failed(HR)) then
      begin
        SetTaskStatus(DSEStatus_Error, DSEError_NotApplyVideoAdvanced);
      end;
    end;
  end;
  if (FTaskProcess.Status <> DSEStatus_PreProcess) then exit;
end;

destructor TEncodeWMVThread.Destroy;
begin
  inherited Destroy;

  if (FASFWriter <> nil) then
  begin
    FASFWriter.FilterGraph := nil;
    FreeAndNil(FASFWriter);
  end;
end;

procedure TEncodeWMVThread.BufferPassCallback(Sender: TObject; pNSSBuffer3: INSSBuffer3; pPin: IPin;
                                            prtStart, prtEnd: PReferenceTime);
var
  HR: HResult;
  Interlaced: Byte;
  PixelRatio: Word;
begin
  if (FProfile^.HasVideo) then
  begin
    with (PWMVideoAdvanced(FProfile^.VideoInfo.AdvancedData)^) do
    begin
      if FrameType in [FT_Interlaced_BottomFieldFirst, FT_Interlaced_TopFieldFirst] then
      begin
        case FrameType of
         FT_Interlaced_BottomFieldFirst: Interlaced := WM_CT_INTERLACED or WM_CT_BOTTOM_FIELD_FIRST;
         FT_Interlaced_TopFieldFirst: Interlaced := WM_CT_INTERLACED or WM_CT_TOP_FIELD_FIRST;
         else Interlaced := WM_CT_INTERLACED;
        end;

        HR := pNSSBuffer3.SetProperty(WM_SampleExtensionGUID_ContentType, @Interlaced, WM_SampleExtension_ContentType_Size);
      end;

      if PixelAspectRatio <> PAR_Square then
      begin
        PixelRatio := PixelAspectRatios[PixelAspectRatio];
        HR := pNSSBuffer3.SetProperty(WM_SampleExtensionGUID_PixelAspectRatio, @PixelRatio, WM_SampleExtension_PixelAspectRatio_Size);
//        ShowMessage(IntToStr(HR));
//      if Failed(Result) then exit;
      end;
    end;
  end;
end;

procedure TEncodeWMVThread.DoEncode;
var
  HR: HResult;
  FileSourceAsync: IBaseFilter;
  LAVSplitter: IBaseFilter;
  LAVVideo: IBaseFilter;
  LAVAudio: IBaseFilter;
  AudioMultiplxer: IBaseFilter;
  AudioMixer: IBaseFilter;
  AM: IAudioMixer;

  StreamSelect: IAMStreamSelect;
  AudioNullRenderer: IBaseFilter;

  StreamCount, I, C, N: Cardinal;
  StmPMT: PAMMediaType;
  StmFlags: DWORD;
  StmLCID: LCID;
  StmGroup: DWORD;
  StmName: PWideChar;
  StmObject: IUnknown;
  StmUnk: IUnknown;

//  HasVideo: Boolean;
//  HasAudio: Boolean;
//  AudioOutTrackCount: Cardinal;

  SplitterOutPin: IPin;

  VideoInPin, VideoOutPin: IPin;

  VideoConfirm: IBaseFilter;
  VideoConfirming: IGSVideoConfirming;
  VideoConfirmParams: TGSVideoConformingParams;
  VideoConfrimInPin, VideoConfrimOutPin: IPin;

  VideoMediaType: TAMMediaType;
  VideoFrameRate: Double;
  VideoBitmapInfoHeader: TBitmapInfoHeader;

  AudioInPin, AudioOutPin: IPin;
  AudioMultiplxerInPin, AudioMultiplxerOutPin: IPin;

  AudioConfirm: IBaseFilter;
  AudioConfirming2: IGSAudioConfirming2;
  AudioConfirmParams2: TGSAudioConformingParams2;
  AudioConfrimInPin, AudioConfrimOutPin: IPin;

  AudioMixerInPin, AudioMixerOutPin: IPin;
  AudioGrabberInPin, AudioGrabberOutPin: IPin;
  AudioNullRendererInPin: IPin;

  MediaFilter: IMediaFilter;

  EnumMT: IEnumMediaTypes;
  pmt: PAMMediaType;

  PWfxExt: PWaveFormatExtensible;

  EventCode: Longint;

  Duration: Int64;

  CurrentPos: Int64;

begin
  inherited;

  if (FTaskProcess.Status <> DSEStatus_PreProcess) then exit;

  Inc(FTaskProcess.Passes);
  try
    // Audio Multiplexer
    HR := CoCreateInstance(CLSID_GSAudioMultiplexerFilter, nil, CLSCTX_INPROC, IID_IBaseFilter, AudioMultiplxer);
    if (Failed(HR)) then
    begin
      Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not create filter "AudioMultiplxer", TaskID: %d', [FTask.TaskID])]));
      exit;
    end;

    HR := FFilterGraph.FilterGraph.AddFilter(AudioMultiplxer, 'AudioMultiplxer');
    if (Failed(HR)) then
    begin
      Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add filtr "AudioMultiplxer", TaskID: %d', [FTask.TaskID])]));
      exit;
    end;

{    // Audio Mixer
    HR := CoCreateInstance(CLSID_AudioMixer, nil, CLSCTX_INPROC, IID_IBaseFilter, AudioMixer);
    if (Failed(HR)) then exit;

    HR := FFilterGraph.FilterGraph.AddFilter(AudioMixer, 'AudioMixer');
    if (Failed(HR)) then exit;

    HR := AudioMixer.QueryInterface(IID_IAudioMixer, AM);
    if (Failed(HR)) then exit; }

    I := 0;

    // Load Media File
    HR := AddLavSplitterSource(FFilterGraph.FilterGraph, FSrcFileName, FileSourceAsync, LAVSplitter, StreamSelect, I);
    if (Failed(HR)) then
    begin
      Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add splitter source, TaskID: %d, StreamNo: %d, FileName: %s', [FTask.TaskID, I, FSrcFileName])]));
      exit;
    end;

    HR := StreamSelect.Count(StreamCount);
    if (Failed(HR)) then
    begin
      Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not get stream count, TaskID: %d', [FTask.TaskID])]));
      exit;
    end;

    if (StreamCount <= 0) then
    begin
      SetTaskStatus(DSEStatus_Error, DSEError_NotHasVideoAndAudioStream);
      exit;
    end;

//    HasVideo := False;
//    HasAudio := False;
//    AudioOutTrackCount := 0;

    while (I < StreamCount) do
    begin
      if (I > 0) then
      begin
        HR := AddLavSplitterSource(FFilterGraph.FilterGraph, FSrcFileName, FileSourceAsync, LAVSplitter, StreamSelect, I);
        if (Failed(HR)) then
        begin
          Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add splitter source, TaskID: %d, StreamNo: %d, FileName: %s', [FTask.TaskID, I, FSrcFileName])]));
          exit;
        end;
      end;

      try
        HR := StreamSelect.Info(I, StmPMT, StmFlags, StmLCID, StmGroup, StmName, StmObject, StmUnk);
        if (Failed(HR)) then
        begin
          Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not get stream information, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
          exit;
        end;

        HR := StreamSelect.Enable(I, AMSTREAMSELECTENABLE_ENABLE);
        if (Failed(HR)) then
        begin
          Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not enable stream select, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
          exit;
        end;

        if (IsEqualGUID(StmPMT^.majortype, MEDIATYPE_Video)) then
        begin
          Inc(FSrcVideoStreamCount);
          try
            HR := FindPinOnFilter(LAVSplitter, PINDIR_OUTPUT, MEDIATYPE_Video, SplitterOutPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found video splitter outpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            // Lav Video Decoder
            HR := CoCreateInstance(CLSID_LAVVideo, nil, CLSCTX_INPROC, IID_IBaseFilter, LAVVideo);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not create filter "LAVVideo", TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FFilterGraph.FilterGraph.AddFilter(LAVVideo, 'LAVVideo');
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add filtr "LAVVideo", TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FindPinOnFilter(LAVVideo, PINDIR_INPUT, VideoInPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found video inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FFilterGraph.FilterGraph.Connect(SplitterOutPin, VideoInPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect video spitter outpin to video inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FindPinOnFilter(LAVVideo, PINDIR_OUTPUT, VideoOutPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found video outpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;
          finally
            SplitterOutPin := nil;
//            VideoInPin := nil;
//            VideoOutPin := nil;
          end;
        end
        else if (IsEqualGUID(StmPMT^.majortype, MEDIATYPE_Audio)) and
//                (IsEqualGUID(StmPMT^.subtype, MEDIASUBTYPE_PCM)) and
                (IsEqualGUID(StmPMT^.formattype, FORMAT_WaveFormatEx)) then
        begin
          Inc(FSrcAudioStreamCount);
          try
//            HR := StreamSelect.Enable(I, AMSTREAMSELECTENABLE_ENABLE);
//            if (Failed(HR)) then exit;

            HR := FindPinOnFilter(LAVSplitter, PINDIR_OUTPUT, MEDIATYPE_Audio, SplitterOutPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audio splitter outpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            // Lav Audio Decoder
            HR := CoCreateInstance(CLSID_LAVAudio, nil, CLSCTX_INPROC, IID_IBaseFilter, LAVAudio);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not create LAVAudio "LAVAudio", TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FFilterGraph.FilterGraph.AddFilter(LAVAudio, 'LAVAudio');
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add filtr "LAVAudio", TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FindPinOnFilter(LAVAudio, PINDIR_INPUT, AudioInPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audio inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FFilterGraph.FilterGraph.Connect(SplitterOutPin, AudioInPin);
            if (Failed(HR)) then
            begin
              Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect audio spitter outpin to audio inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
              exit;
            end;

            HR := FindPinOnFilter(LAVAudio, PINDIR_OUTPUT, AudioOutPin);
            if (Failed(HR)) then exit;

            AudioOutPin.EnumMediaTypes(EnumMT);
            while (S_OK = EnumMT.Next(1, pmt, nil)) do
              if (IsEqualGUID(pmt^.subtype, MEDIASUBTYPE_PCM)) then
              begin
                // Audio Multiplxer
                HR := FindPinOnFilter(AudioMultiplxer, PINDIR_INPUT, AudioMultiplxerInPin);
                if (Failed(HR)) then
                begin
                  Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audiomultiplxer inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
                  break;
                end;

                HR := FFilterGraph.FilterGraph.ConnectDirect(AudioOutPin, AudioMultiplxerInPin, pmt);
                if (Failed(HR)) then
                begin
                  Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect audio outpin to audiomultiplxer inpur inpin, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
                  break;
                end;

{                // Audio Mixer
                HR := FindPinOnFilter(AudioMixer, PINDIR_INPUT, AudioMixerInPin);
                if (Failed(HR)) then break;

//                HR := FFilterGraph.FilterGraph.ConnectDirect(AudioOutPin, AudioMixerInPin, pmt);
//                if (Failed(HR)) then break;

                HR := FFilterGraph.FilterGraph.Connect(AudioOutPin, AudioMixerInPin);
                if (Failed(HR)) then break;

                PWfxExt := PWaveFormatExtensible(pmt^.pbFormat);
                for C := 0 to PWfxExt^.Format.nChannels - 1 do
                begin
                  for N := 0 to FProfile^.AudioInfo.Channels - 1 do
                  begin
                    if ((FSrcAudioStreamCount - 1 + C) = N) then
                      HR := AM.SetGain(FSrcAudioStreamCount - 1, C, 0, N, 1.0)
                    else
                      HR := AM.SetGain(FSrcAudioStreamCount - 1, C, 0, N, 0.0);

                    if (Failed(HR)) then break;
                  end;
                end; }

                break;
              end;
          finally
            SplitterOutPin := nil;
            AudioInPin := nil;
            AudioOutPin := nil;
            AudioMultiplxerInPin := nil;
//            AudioMixerInPin := nil;
          end;
        end
        else
        begin
          HR := FFilterGraph.FilterGraph.RemoveFilter(LAVSplitter);
          if (Failed(HR)) then
          begin
            Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not remove filter video or audio splitter, TaskID: %d, StreamNo: %d', [FTask.TaskID, I])]));
            break;
          end;
        end;
      finally
        LAVSplitter := nil;
        StreamSelect := nil;
        LAVAudio := nil;
      end;
      if (FSrcAudioStreamCount > FProfile^.AudioInfo.Channels - 1) then break;

      Inc(I);
    end;

    if (VideoOutPin <> nil) and (FASFWriter.VideoInput <> nil) then
    begin
{      HR := CoCreateInstance(CLSID_GSVideoConfirming, nil, CLSCTX_INPROC, IID_IBaseFilter, VideoConfirm);
      if (Failed(HR)) then exit;

      if (VideoConfirm = nil) then exit;

      HR := VideoConfirm.QueryInterface(IID_IGSVideoConfirming, VideoConfirming);
      if (Failed(HR)) then exit;

      HR := FFilterGraph.FilterGraph.AddFilter(VideoConfirm, 'VideoConfirming');
      if (Failed(HR)) then exit;

      HR := FindPinOnFilter(VideoConfirm, PINDIR_INPUT, VideoConfrimInPin);
      if (Failed(HR)) then exit;

      HR := FFilterGraph.FilterGraph.Connect(VideoOutPin, VideoConfrimInPin);
      if (Failed(HR)) then exit;

      HR := VideoConfrimInPin.ConnectionMediaType(VideoMediaType);
      if (Failed(HR)) then exit;

      if (IsEqualGUID(VideoMediaType.majortype, MEDIATYPE_Video)) then
      begin
//            ShowMessage(GUIDToString(VideoMediaType.formattype));
        if (VideoMediaType.cbFormat > 0) and (Assigned(VideoMediaType.pbFormat)) then
        begin
          if (IsEqualGUID(VideoMediaType.formattype, FORMAT_VideoInfo)) then
          begin
            VideoBitmapInfoHeader := PVideoInfoHeader(VideoMediaType.pbFormat)^.bmiHeader;
            VideoFrameRate        := (1 / PVideoInfoHeader(VideoMediaType.pbFormat)^.AvgTimePerFrame) * 10000000;
          end
          else if (IsEqualGUID(VideoMediaType.formattype, FORMAT_VideoInfo2)) then
          begin
            VideoBitmapInfoHeader := PVideoInfoHeader2(VideoMediaType.pbFormat)^.bmiHeader;
            VideoFrameRate        := (1 / PVideoInfoHeader2(VideoMediaType.pbFormat)^.AvgTimePerFrame) * 10000000;
          end
          else exit;
          if VideoFrameRate <= 0 then VideoFrameRate := 1
          else VideoFrameRate := Round(VideoFrameRate * 100) / 100;
        end
        else exit;
      end
      else exit;

      HR := VideoConfirming.GetParams(VideoConfirmParams);
      if Failed(HR) then exit;

      with VideoConfirmParams do
      begin
        // Video confirm filter (cut 처리)
        if (FProfile.VideoInfo.ResizeInfo.UseCut) then
        begin
          UseRegion := 1;
          VideoParams.Region := GetResizeRegion(VideoBitmapInfoHeader.biWidth,
                                                VideoBitmapInfoHeader.biHeight,
                                                FProfile^.VideoInfo.Width,
                                                FProfile^.VideoInfo.Height,
                                                VideoBitmapInfoHeader.biWidth / VideoBitmapInfoHeader.biHeight);
        end;

        // Video confirm filter (resize 처리)
        if (FProfile.VideoInfo.ResizeInfo.UseResize) then
        begin
          UseSize := 1;
          ResizeMethods      := TGSResizeMethods(FProfile^.VideoInfo.ResizeInfo.Method);
          ResizeAlgorithms   := TGSResizeAlgorithms(FProfile^.VideoInfo.ResizeInfo.Algorithm);
          VideoParams.Width  := FProfile^.VideoInfo.Width;
          VideoParams.Height := FProfile^.VideoInfo.Height;
        end;

        HR := VideoConfirming.SetParams(@VideoConfirmParams);
        if Failed(HR) then exit;

//            HR := VideoConfirming.GetParams(VideoConfirmParams);
//            if Failed(HR) then exit;

        HR := FindPinOnFilter(VideoConfirm, PINDIR_OUTPUT, VideoConfrimOutPin);
        if Failed(HR) then exit;

        HR := FFilterGraph.FilterGraph.Connect(VideoConfrimOutPin, FASFWriter.VideoInput);
        if Failed(HR) then exit;
      end; }

        HR := FFilterGraph.FilterGraph.Connect(VideoOutPin, FASFWriter.VideoInput);
        if Failed(HR) then
        begin
          Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect video outpin to writer video inpin, TaskID: %d', [FTask.TaskID])]));
          exit;
        end;
    end;

//    SaveGraphFile(FFilterGraph.FilterGraph, 'C:\1.grf');
    SaveGraphFile(FFilterGraph.FilterGraph, Format('%s%d_1.grf', [ExtractFilePath(Application.ExeName), FTask.TaskID]));

    // 추후 AudioMixer 필터에 연결 후 처리해야 함
    if (FSrcAudioStreamCount > 0) and Assigned(FASFWriter.AudioInput) then
    begin
      HR := FindPinOnFilter(AudioMultiplxer, PINDIR_OUTPUT, AudioMultiplxerOutPin);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audiomultiplexer outpin, TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := CoCreateInstance(CLSID_GSAudioConfirming, nil, CLSCTX_INPROC, IID_IBaseFilter, AudioConfirm);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not create filter "AudioConfirming", TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      if (AudioConfirm = nil) then exit;

      HR := AudioConfirm.QueryInterface(IID_IGSAudioConfirming2, AudioConfirming2);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not get interface "AudioConfirming2", TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := FFilterGraph.FilterGraph.AddFilter(AudioConfirm, 'AudioConfirming');
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not add filter "AudioConfirming", TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := AudioConfirming2.GetParams2(AudioConfirmParams2);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not get param2 interface "AudioConfirming2", TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      with AudioConfirmParams2 do
      begin
        Params.SampleRate    := FProfile.AudioInfo.SampleRate;
        Params.ChannelsCount := FProfile.AudioInfo.Channels;
        case FProfile.AudioInfo.Bits of
          8: Params.Format := bpsf8Integer;
          16: Params.Format := bpsf16Integer;
          24: Params.Format := bpsf24Integer;
          32: Params.Format := bpsf32Integer;
        end;

        UseSampleRate := 1;
        UseChannelsCount := 1;
        UseFormat := 1;

        MixerMode := mmAsIs;
        AllowedInputFormats := 31;
      end;

      HR := AudioConfirming2.SetParams2(@AudioConfirmParams2);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not set param2 interface "AudioConfirming2", TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

//      HR := AudioConfirming2.GetParams2(AudioConfirmParams2);
//      if Failed(HR) then exit;

      HR := FindPinOnFilter(AudioConfirm, PINDIR_INPUT, AudioConfrimInPin);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audioconfirming inpin, TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := FFilterGraph.FilterGraph.Connect(AudioMultiplxerOutPin, AudioConfrimInPin);
      if (Failed(HR)) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect audiomultiplxer outpin to audioconfirm inpin, TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := FindPinOnFilter(AudioConfirm, PINDIR_OUTPUT, AudioConfrimOutPin);
      if Failed(HR) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not found audioconfirming outpin, TaskID: %d', [FTask.TaskID])]));
        exit;
      end;

      HR := FFilterGraph.FilterGraph.Connect(AudioConfrimOutPin, FASFWriter.AudioInput);
      if Failed(HR) then
      begin
        Assert(False, GetLogStr(DSELog_Abnormal, @RSE_DESCRIPTION, [Format('Not connect audioconfirm outpin to wrtier audio inpin, TaskID: %d', [FTask.TaskID])]));
        exit;
      end;


{      HR := AM.SetOutputSampleRate(0, FProfile^.AudioInfo.SampleRate);
      if (Failed(HR)) then exit;

      HR := AM.SetOutputChannels(0, FProfile^.AudioInfo.Channels);
      if (Failed(HR)) then exit;

      HR := AM.SetOutputBits(0, FProfile^.AudioInfo.Bits);
      if (Failed(HR)) then exit;

      HR := FindPinOnFilter(AudioMixer, PINDIR_OUTPUT, AudioMixerOutPin);
      if (Failed(HR)) then exit;

{            AudioMixerOutPin.EnumMediaTypes(EnumMT);
            while (S_OK = EnumMT.Next(1, pmt, nil)) do
              ShowMessage(GUIDToString(pmt^.majortype));

            FASFWriter.AudioInput.EnumMediaTypes(EnumMT);
            while (S_OK = EnumMT.Next(1, pmt, nil)) do
              ShowMessage(GUIDToString(pmt^.majortype)); }
{
      HR := FFilterGraph.FilterGraph.Connect(AudioMixerOutPin, FASFWriter.AudioInput);
      if (Failed(HR)) then exit; }
    end;

//    SaveGraphFile(FFilterGraph.FilterGraph, 'C:\1.grf');
    SaveGraphFile(FFilterGraph.FilterGraph, Format('%s%d_2.grf', [ExtractFilePath(Application.ExeName), FTask.TaskID]));

    HR := FASFWriter.QueryInterface(IMediaSeeking, FMediaSeeking);
    if (Failed(HR)) then exit;

//        HR := FFilterGraph.QueryInterface(IMediaSeeking, FMediaSeeking);
//        if Failed(HR) then exit;

    HR := FMediaSeeking.GetDuration(FTaskProcess.Duration);
    if (Failed(HR)) then exit;

    HR := FFilterGraph.QueryInterface(IID_IMediaEvent, FMediaEvent);
    if (Failed(HR)) then exit;

    HR := FFilterGraph.QueryInterface(IID_IMediaFilter, MediaFilter);
    if Failed(HR) then exit;

    HR := MediaFilter.SetSyncSource(nil);
    if Failed(HR) then exit;

    SetTaskStatus(DSEStatus_Processing, DSEError_NoError);

    FProcessThread := TProcessThread.Create(Self);
    try
      FProcessThread.Resume;

      FFilterGraph.Play;
      try
        EventCode := 0;
        while (not Terminated) do
        begin
          HR := FMediaEvent.WaitForCompletion(1000, EventCode);
//            if Failed(HR) then break;

          if (EventCode in [EC_COMPLETE, EC_ERRORABORT, EC_USERABORT, EC_PREPROCESS_COMPLETE]) then
            break;

{        FMediaSeeking.GetCurrentPosition(CurrentPos);
        Assert(False, GetLogStr(lsNormal, @RSE_DESCRIPTION, [Format('%d, %d', [Duration, CurrentPos])]));

        if (CurrentPos >= Duration) then
        begin
          Assert(False, GetLogStr(lsNormal, @RSE_DESCRIPTION, ['Current position equal or greater then Duration']));
          HR := S_OK;
          EventCode := EC_COMPLETE;
          break;
        end; }
        end;

        if (EventCode <> EC_COMPLETE) and (FTaskProcess.Process >= 100) then
        begin
          HR := S_OK;
          EventCode := EC_COMPLETE;
        end;

//            EventCode := WaitForCompletion;
/////
//        EventCode := WaitForCompletion;
//        Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Finish WaitForCompletion, TaskID: %d', [FTask.TaskID])]));
      finally
        FFilterGraph.Stop;
        Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Filtergraph stop, TaskID: %d', [FTask.TaskID])]));
      end;

      if (EventCode = EC_USERABORT) then exit;
      if (Terminated) then exit;

      // If we're using multipass encode, run again
      if (FASFWriter.MultiPass) then
      begin
        Inc(FTaskProcess.Passes);
        if (EventCode <> EC_PREPROCESS_COMPLETE) then
        begin
          SetTaskStatus(DSEStatus_Error, DSEError_NotPreprocessCompleted);
          exit;
        end;

        CurrentPos := 0;
        HR := FMediaSeeking.SetPositions(CurrentPos, AM_SEEKING_AbsolutePositioning,
                                         FTaskProcess.Duration, AM_SEEKING_NoPositioning);
        if (Failed(HR)) then exit;

        ResetEvent(FEventComplete);

        // Now that preprocessing is done, write the file normally
        FFilterGraph.Play;
        try
          while (not Terminated) do
          begin
            HR := FMediaEvent.WaitForCompletion(1000, EventCode);
//              if Failed(HR) then break;

            if (EventCode in [EC_COMPLETE, EC_ERRORABORT, EC_USERABORT, EC_PREPROCESS_COMPLETE]) then
              break;
          end;

          if (EventCode <> EC_COMPLETE) and (FTaskProcess.Process >= 100) then
          begin
            HR := S_OK;
            EventCode := EC_COMPLETE;
          end;

//          EventCode := WaitForCompletion;
//          Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Finish WaitForCompletion, TaskID: %d', [FTask.TaskID])]));
        finally
          FFilterGraph.Stop;
          Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Filtergraph stop, TaskID: %d', [FTask.TaskID])]));
        end;
      end;
    finally
      FProcessThread.Terminate;
      Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Terminate process thread, TaskID: %d', [FTask.TaskID])]));
      FProcessThread.WaitFor;
      Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Finish waitfor process thread, TaskID: %d', [FTask.TaskID])]));
      FreeAndNil(FProcessThread);
      Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Free process thread, TaskID: %d', [FTask.TaskID])]));

      case EventCode of
        EC_COMPLETE:
          SetTaskStatus(DSEStatus_Success, DSEError_NoError);
        EC_USERABORT:
          SetTaskStatus(DSEStatus_Canceled, DSEError_NoError);
        EC_ERRORABORT:
          SetTaskStatus(DSEStatus_Error, DSEError_UnKnown);
        else
          SetTaskStatus(DSEStatus_Error, DSEError_UnKnown);
      end;
    end;
  finally
    FMediaSeeking := nil;
    FMediaEvent   := nil;

    AudioMultiplxer   := nil;
//    AudioMixer   := nil;
    LAVSplitter       := nil;
    LAVVideo          := nil;
    LAVAudio          := nil;
    StreamSelect      := nil;
    AudioNullRenderer := nil;

    SplitterOutPin         := nil;
    VideoInPin   := nil;
    VideoOutPin  := nil;;
    AudioInPin   := nil;
    AudioOutPin  := nil;;
    AudioMultiplxerInPin   := nil;
    AudioMultiplxerOutPin  := nil;;
//    AudioMixerInPin   := nil;
//    AudioMixerOutPin  := nil;;
    AudioGrabberInPin      := nil;
    AudioGrabberOutPin     := nil;
    AudioNullRendererInPin := nil;

    MediaFilter := nil;

    if (Failed(HR)) then
      SetTaskStatus(DSEStatus_Error, DSEError_UnKnown);
  end;
end;

end.
