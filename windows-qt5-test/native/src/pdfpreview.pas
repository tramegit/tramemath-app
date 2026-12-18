unit PDFPreview;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils;
type
 TPDFPageSize=record Width,Height:Double end;
 TPDFPageSizes=array of TPDFPageSize;
 TPDFPreview=class
 private FDocument:Pointer; FData:TMemoryStream;
 public
  constructor Create(const FileName:string);
  destructor Destroy; override;
  function Sizes:TPDFPageSizes;
  procedure RenderPage(Page,DPI:Integer; const FileName:string);
 end;
implementation
uses Math,FPImage,FPWritePNG;
const DLL='pdfium.dll';
procedure FPDF_InitLibrary; cdecl; external DLL;
procedure FPDF_DestroyLibrary; cdecl; external DLL;
function FPDF_LoadMemDocument(Data:Pointer; Size:LongInt; Password:PAnsiChar):Pointer; cdecl; external DLL;
procedure FPDF_CloseDocument(Doc:Pointer); cdecl; external DLL;
function FPDF_GetPageCount(Doc:Pointer):LongInt; cdecl; external DLL;
function FPDF_LoadPage(Doc:Pointer; Index:LongInt):Pointer; cdecl; external DLL;
procedure FPDF_ClosePage(Page:Pointer); cdecl; external DLL;
function FPDF_GetPageWidth(Page:Pointer):Double; cdecl; external DLL;
function FPDF_GetPageHeight(Page:Pointer):Double; cdecl; external DLL;
function FPDFBitmap_Create(W,H,Alpha:LongInt):Pointer; cdecl; external DLL;
procedure FPDFBitmap_Destroy(Bitmap:Pointer); cdecl; external DLL;
procedure FPDFBitmap_FillRect(Bitmap:Pointer; L,T,W,H:LongInt; Color:Cardinal); cdecl; external DLL;
procedure FPDF_RenderPageBitmap(Bitmap,Page:Pointer; X,Y,W,H,Rotate,Flags:LongInt); cdecl; external DLL;
function FPDFBitmap_GetBuffer(Bitmap:Pointer):Pointer; cdecl; external DLL;
function FPDFBitmap_GetStride(Bitmap:Pointer):LongInt; cdecl; external DLL;
var Lock:TRTLCriticalSection;
constructor TPDFPreview.Create(const FileName:string);
begin
 inherited Create; FData:=TMemoryStream.Create; FData.LoadFromFile(FileName);
 if FData.Size>High(LongInt) then raise Exception.Create('The PDF is too large for preview.');
 EnterCriticalSection(Lock);
 try FDocument:=FPDF_LoadMemDocument(FData.Memory,FData.Size,nil) finally LeaveCriticalSection(Lock) end;
 if FDocument=nil then raise Exception.Create('Could not open the preview PDF.');
end;
destructor TPDFPreview.Destroy;
begin
 EnterCriticalSection(Lock);
 try if FDocument<>nil then FPDF_CloseDocument(FDocument) finally LeaveCriticalSection(Lock) end;
 FData.Free; inherited Destroy;
end;
function TPDFPreview.Sizes:TPDFPageSizes;
var I:Integer; P:Pointer;
begin
 Result:=nil; EnterCriticalSection(Lock);
 try
  SetLength(Result,FPDF_GetPageCount(FDocument));
  for I:=0 to High(Result) do begin
   P:=FPDF_LoadPage(FDocument,I); if P=nil then raise Exception.Create('Could not load PDF page.');
   try Result[I].Width:=FPDF_GetPageWidth(P); Result[I].Height:=FPDF_GetPageHeight(P)
   finally FPDF_ClosePage(P) end;
  end;
 finally LeaveCriticalSection(Lock) end;
end;
procedure TPDFPreview.RenderPage(Page,DPI:Integer; const FileName:string);
var P,B:Pointer; W,H,X,Y,Stride:Integer; Row: PByte; C:TFPColor; Img:TFPMemoryImage; Writer:TFPWriterPNG;
begin
 if (DPI<36) or (DPI>288) then raise Exception.Create('Preview resolution out of range.');
 EnterCriticalSection(Lock);
 try
  if (Page<1) or (Page>FPDF_GetPageCount(FDocument)) then raise Exception.Create('Preview page out of range.');
  P:=FPDF_LoadPage(FDocument,Page-1); if P=nil then raise Exception.Create('Could not load PDF page.');
  try
   W:=Max(1,Ceil(FPDF_GetPageWidth(P)*DPI/72)); H:=Max(1,Ceil(FPDF_GetPageHeight(P)*DPI/72));
   if Int64(W)*H>50000000 then raise Exception.Create('Preview page is too large.');
   B:=FPDFBitmap_Create(W,H,0); if B=nil then raise Exception.Create('Not enough memory for preview.');
   try
    FPDFBitmap_FillRect(B,0,0,W,H,$FFFFFFFF); FPDF_RenderPageBitmap(B,P,0,0,W,H,0,1);
    Img:=TFPMemoryImage.Create(W,H);
    try
     Stride:=FPDFBitmap_GetStride(B); C.Alpha:=$FFFF;
     for Y:=0 to H-1 do begin
      Row:=PByte(FPDFBitmap_GetBuffer(B))+Y*Stride;
      for X:=0 to W-1 do begin
       C.Blue:=Row[0]*257; C.Green:=Row[1]*257; C.Red:=Row[2]*257;
       Img.Colors[X,Y]:=C; Inc(Row,4);
      end;
     end;
     Writer:=TFPWriterPNG.Create;
     try Writer.UseAlpha:=False; Img.SaveToFile(FileName,Writer) finally Writer.Free end;
    finally Img.Free end;
   finally FPDFBitmap_Destroy(B) end;
  finally FPDF_ClosePage(P) end;
 finally LeaveCriticalSection(Lock) end;
end;
initialization
 InitCriticalSection(Lock); FPDF_InitLibrary;
finalization
 FPDF_DestroyLibrary; DoneCriticalSection(Lock);
end.
