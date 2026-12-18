program TestClipboardQt5;
{$mode objfpc}{$H+}
uses
 {$IFDEF UNIX}cthreads,{$ENDIF}
 Interfaces, Forms, Classes, SysUtils, Graphics, Qt5, ClipboardImages,
 IntfGraphics, FPImage{$IFDEF WINDOWS}, Windows{$ENDIF};
var CB:QClipboardH; Img:QImageH; Data:QByteArrayH; Buffer:QBufferH;
 MIME:QMimeDataH; Kind:WideString; Folder, Path:string; Pic:TPicture;
 {$IFDEF WINDOWS}Owner:HWND; DIB:array[0..63] of Byte; Header:PBitmapInfoHeader;{$ENDIF}
 Failed:Boolean; I,J,K:Integer;

procedure Check(OK:Boolean; const Msg:string);
begin if not OK then raise Exception.Create(Msg) end;

procedure Verify(const Name:string; Transparent:Boolean);
var P:TPicture; Pixels:TLazIntfImage; C:TFPColor;
begin
 Application.ProcessMessages;
 Pic.Clear; ReadClipboardImage(Pic);
 Check((Pic.Width=3) and (Pic.Height=2),Name+': dimensions');
 Path:=SaveClipboardImage(Folder,nil,Name+'.png');
 // Check the saved PNG, not merely that the clipboard reports an image.
 P:=TPicture.Create;
 try
  P.LoadFromFile(Path);
  Check((P.Width=3) and (P.Height=2),Name+': saved dimensions');
  Pixels:=TRasterImage(P.Graphic).CreateIntfImage;
  try
   C:=Pixels.Colors[0,0];
   Check((C.Red shr 8=$33) and (C.Green shr 8=$66) and (C.Blue shr 8=$99),Name+': pixel color');
   if Transparent then Check(Pixels.Colors[1,1].Alpha shr 8=$80,Name+': alpha');
  finally Pixels.Free end;
 finally P.Free end;
 Failed:=False;
 try SaveClipboardImage(Folder,Pic,Name+'.png') except on E:Exception do Failed:=True end;
 Check(Failed,Name+': refuses overwrite');
 SysUtils.DeleteFile(Path);
 WriteLn('PASS ',Name);
end;

{$IFDEF WINDOWS}
procedure SetNative(Fmt:UINT; P:Pointer; N:SizeUInt);
var H:THandle; Dest:Pointer;
begin
 H:=GlobalAlloc(GMEM_MOVEABLE,N);
 Check(H<>0,'GlobalAlloc');
 try
  Dest:=GlobalLock(H); Check(Dest<>nil,'GlobalLock');
  Move(P^,Dest^,N); GlobalUnlock(H);
  Check(OpenClipboard(Owner),'OpenClipboard');
  try
   Check(EmptyClipboard,'EmptyClipboard');
   Check(SetClipboardData(Fmt,H)<>0,'SetClipboardData');
   H:=0; // system owns the clipboard memory now
  finally CloseClipboard end;
 finally if H<>0 then GlobalFree(H) end;
end;
{$ENDIF}

begin
 Application.Initialize;
 Randomize; Folder:=IncludeTrailingPathDelimiter(GetTempDir(False))+'TRAME Math clipboard '+IntToStr(Random(MaxInt));
 Pic:=TPicture.Create; Img:=nil; Data:=nil; Buffer:=nil;
 {$IFDEF WINDOWS}Owner:=0;{$ENDIF}
 try
 try
  Check(ForceDirectories(Folder),'Create temp directory');
  CB:=QGuiApplication_clipboard(); Check(CB<>nil,'Get Qt clipboard');
  Img:=QImage_Create(3,2,QImageFormat_ARGB32);
  QImage_fill(Img,LongWord($FF336699)); QImage_setPixel(Img,1,1,$80336699);
  QClipboard_setImage(CB,Img); Verify('qt-image',True);
  Data:=QByteArray_Create(); Buffer:=QBuffer_Create2(Data);
  Check(QBuffer_open(Buffer,QIODeviceWriteOnly),'Open PNG buffer');
  Check(QImage_save(Img,QIODeviceH(Buffer),'PNG'),'Encode test PNG');
  QBuffer_destroy(Buffer); Buffer:=nil;
  Kind:='image/png'; MIME:=QMimeData_Create();
  QMimeData_setData(MIME,@Kind,Data); QClipboard_setMimeData(CB,MIME);
  Verify('png-mime',True);
  {$IFDEF WINDOWS}
  Owner:=CreateWindowExW(0,PWideChar(WideString('STATIC')),PWideChar(WideString('TRAME Math clipboard test')),WS_POPUP,0,0,1,1,0,0,HInstance,nil);
  Check(Owner<>0,'Create native clipboard owner');
  SetNative(RegisterClipboardFormatW(PWideChar(WideString('PNG'))),QByteArray_constData(Data),QByteArray_size(Data));
  Verify('windows-registered-png',True);
  // 3x2 bottom-up BI_RGB DIB, 24 bit, each row padded to 12 bytes.
  FillChar(DIB,SizeOf(DIB),0); Header:=PBitmapInfoHeader(@DIB[0]);
  Header^.biSize:=40; Header^.biWidth:=3; Header^.biHeight:=2;
  Header^.biPlanes:=1; Header^.biBitCount:=24; Header^.biSizeImage:=24;
  for I:=0 to 1 do for J:=0 to 2 do begin
   K:=40+I*12+J*3; DIB[K]:=$99; DIB[K+1]:=$66; DIB[K+2]:=$33;
  end;
  SetNative(CF_DIB,@DIB[0],SizeOf(DIB));
  Verify('windows-cf-dib',False);
  {$ENDIF}
  QClipboard_clear(CB); Application.ProcessMessages;
  Failed:=False;
  try ReadClipboardImage(Pic) except on E:Exception do Failed:=True end;
  Check(Failed,'Empty clipboard should reject'); WriteLn('PASS empty clipboard');
  WriteLn('PASS clipboard tests');
 except on E:Exception do begin WriteLn('FAIL: ',E.Message); ExitCode:=1 end end;
 finally
  {$IFDEF WINDOWS}if Owner<>0 then DestroyWindow(Owner);{$ENDIF}
  if Buffer<>nil then QBuffer_destroy(Buffer);
  if Data<>nil then QByteArray_destroy(Data);
  if Img<>nil then QImage_destroy(Img);
  Pic.Free; RemoveDir(Folder);
 end;
end.
