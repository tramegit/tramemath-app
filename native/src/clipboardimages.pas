unit ClipboardImages;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Graphics;
procedure ReadClipboardImage(Picture:TPicture);
function SuggestedImageName:string;
function ImageFilePath(const Folder,Name:string):string;
function SaveClipboardImage(const Folder:string; Source:TPicture=nil; const Name:string=''):string;
implementation
uses Clipbrd, Qt5{$IFDEF WINDOWS}, Windows, WinFileCompat{$ELSE}, BaseUnix{$ENDIF};

function LoadPNG(Picture:TPicture; Bytes:Pointer; Size:SizeInt):Boolean;
var Stream:TMemoryStream; PNG:TPortableNetworkGraphic;
begin
 Result:=False;
 if (Bytes=nil) or (Size<=0) or (Size>256*1024*1024) then Exit;
 Stream:=TMemoryStream.Create; PNG:=TPortableNetworkGraphic.Create;
 try
  try
   Stream.WriteBuffer(Bytes^,Size); Stream.Position:=0;
   PNG.LoadFromStream(Stream);
   if not PNG.Empty then begin Picture.Assign(PNG); Result:=True end;
  except on E:Exception do Result:=False end;
 finally PNG.Free; Stream.Free end;
end;

function ReadQtImage(Picture:TPicture):Boolean;
var CB:QClipboardH; MIME:QMimeDataH; Img:QImageH;
 Data:QByteArrayH; Buffer:QBufferH; Kind:WideString;
begin
 Result:=False; CB:=QGuiApplication_clipboard();
 if CB=nil then Exit;
 Data:=QByteArray_Create();
 try
  // Read lossless PNG directly when available, preserving its alpha channel.
  MIME:=QClipboard_mimeData(CB);
  Kind:='image/png';
  if (MIME<>nil) and QMimeData_hasFormat(MIME,@Kind) then begin
   QMimeData_data(MIME,Data,@Kind);
   if LoadPNG(Picture,QByteArray_constData(Data),QByteArray_size(Data)) then Exit(True);
  end;
  // Native Qt converts Windows CF_BITMAP, CF_DIB and CF_DIBV5 into QImage.
  Img:=QImage_Create();
  try
   QClipboard_image(CB,Img);
   if QImage_isNull(Img) then Exit;
   Buffer:=QBuffer_Create2(Data);
   try
    if QBuffer_open(Buffer,QIODeviceWriteOnly or QIODeviceTruncate) then
     if QImage_save(Img,QIODeviceH(Buffer),'PNG') then
      Result:=LoadPNG(Picture,QByteArray_constData(Data),QByteArray_size(Data));
   finally QBuffer_destroy(Buffer) end;
  finally QImage_destroy(Img) end;
 finally QByteArray_destroy(Data) end;
end;

{$IFDEF WINDOWS}
function ReadWindowsPNG(Picture:TPicture):Boolean;
var FormatID:UINT; H:THandle; P:Pointer; N:SizeUInt; Data:TMemoryStream;
begin
 Result:=False; FormatID:=RegisterClipboardFormatW(PWideChar(WideString('PNG')));
 if (FormatID=0) or not OpenClipboard(0) then Exit;
 Data:=TMemoryStream.Create;
 try
  try
   H:=GetClipboardData(FormatID);
   if H<>0 then begin
    N:=GlobalSize(H);
    if (N>0) and (N<=256*1024*1024) then begin
     P:=GlobalLock(H);
     if P<>nil then try Data.WriteBuffer(P^,N) finally GlobalUnlock(H) end;
    end;
   end;
  finally CloseClipboard end;
  Result:=LoadPNG(Picture,Data.Memory,Data.Size);
 finally Data.Free end;
end;
{$ENDIF}

procedure ReadClipboardImage(Picture:TPicture);
begin
 if Picture=nil then raise Exception.Create('No picture destination.');
 Picture.Clear;
 // The LCL format probe is not reliable for all native Windows image formats.
 {$IFDEF WINDOWS}
 if ReadWindowsPNG(Picture) then Exit;
 {$ENDIF}
 if ReadQtImage(Picture) then Exit;
 try
  if Clipboard.HasPictureFormat then Picture.Assign(Clipboard);
 except on E:Exception do Picture.Clear end;
 if (Picture.Graphic=nil) or Picture.Graphic.Empty then
  raise Exception.Create('The clipboard does not contain a readable image. Copy an image and try again.');
end;

function SuggestedImageName:string;
var ID:TGUID;
begin if CreateGUID(ID)<>0 then raise Exception.Create('Could not generate an image filename.'); Result:='image-'+LowerCase(Copy(GUIDToString(ID),2,36))+'.png' end;
function ImageFilePath(const Folder,Name:string):string;
var I:Integer; {$IFDEF WINDOWS}Stem:string;{$ENDIF}
begin
 if (Name='') or (ExtractFileName(Name)<>Name) or (LowerCase(ExtractFileExt(Name))<>'.png') then raise Exception.Create('Enter a PNG filename in the current folder.');
 for I:=1 to Length(Name) do if Name[I] in [#0..#31,'/','\','(',')','[',']','"','*','?',':','<','>','|'] then raise Exception.Create('The image filename contains an unsupported character.');
 {$IFDEF WINDOWS}
 Stem:=UpperCase(Trim(Copy(Name,1,Pos('.',Name)-1)));
 if (Stem='CON') or (Stem='PRN') or (Stem='AUX') or (Stem='NUL') or
    ((Length(Stem)=4) and ((Copy(Stem,1,3)='COM') or (Copy(Stem,1,3)='LPT')) and (Stem[4] in ['0'..'9'])) then
  raise Exception.Create('This filename is reserved by Windows.');
 {$ENDIF}
 Result:=IncludeTrailingPathDelimiter(Folder)+Name;
 if FileExists(Result) or DirectoryExists(Result) then raise Exception.Create('A file with this name already exists.');
end;
function SaveClipboardImage(const Folder:string; Source:TPicture; const Name:string):string;
var Picture:TPicture; PNG:TPortableNetworkGraphic; FileName:string; H:THandle; Stream:THandleStream; Saved:Boolean;
begin
 if not DirectoryExists(Folder) then raise Exception.Create('Image folder not found: '+Folder);
 Picture:=TPicture.Create; PNG:=TPortableNetworkGraphic.Create;
 try
 if Source=nil then ReadClipboardImage(Picture) else Picture.Assign(Source);
 if (Picture.Graphic=nil) or Picture.Graphic.Empty then raise Exception.Create('The clipboard image could not be read.');
 PNG.Assign(Picture.Graphic);
 if Name='' then begin repeat FileName:=SuggestedImageName; Result:=IncludeTrailingPathDelimiter(Folder)+FileName until not FileExists(Result) end
 else Result:=ImageFilePath(Folder,Name);
 // CREATE_NEW/O_EXCL prevents overwriting an existing file even after the check above.
 H:=fpOpen(PChar(Result),O_WRONLY or O_CREAT or O_EXCL,&644);
 if H=THandle(-1) then raise Exception.Create('Could not create image: '+Result);
 Saved:=False;
 try
  Stream:=THandleStream.Create(H);
  try PNG.SaveToStream(Stream); Saved:=True finally Stream.Free end;
 finally
  fpClose(H);
  if not Saved then SysUtils.DeleteFile(Result);
 end;
 finally PNG.Free; Picture.Free end;
end;
end.
