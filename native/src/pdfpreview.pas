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
uses Dynlibs,Math;
type
 TGError=record Domain:LongWord; Code:LongInt; Message:PChar end;
 PGError=^TGError;
var
 LibraryLock:TRTLCriticalSection; LibrariesReady:Boolean;
 Poppler,Cairo,GObject,GLib:TLibHandle;
 NewDocument:function(Data:Pointer; Length:LongInt; Password:PChar; Error:PPointer):Pointer; cdecl;
 PageCount:function(Document:Pointer):LongInt; cdecl;
 GetPage:function(Document:Pointer; Index:LongInt):Pointer; cdecl;
 GetSize:procedure(Page:Pointer; Width,Height:PDouble); cdecl;
 Render:procedure(Page,Context:Pointer); cdecl;
 Unref:procedure(Obj:Pointer); cdecl;
 FreeError:procedure(Error:Pointer); cdecl;
 SurfaceCreate:function(Format,Width,Height:LongInt):Pointer; cdecl;
 SurfaceDestroy:procedure(Surface:Pointer); cdecl;
 SurfaceStatus:function(Surface:Pointer):LongInt; cdecl;
 ContextCreate:function(Surface:Pointer):Pointer; cdecl;
 ContextDestroy:procedure(Context:Pointer); cdecl;
 Scale:procedure(Context:Pointer; X,Y:Double); cdecl;
 SetRGB:procedure(Context:Pointer; R,G,B:Double); cdecl;
 Paint:procedure(Context:Pointer); cdecl;
 WritePNG:function(Surface:Pointer; FileName:PChar):LongInt; cdecl;
procedure Bind(var Target; Handle:TLibHandle; const Name:string);
var P:Pointer;
begin P:=GetProcedureAddress(Handle,Name); if P=nil then raise Exception.Create('PDF preview library function missing: '+Name); Pointer(Target):=P end;
procedure LoadLibraries;
begin
 EnterCriticalSection(LibraryLock);
 try
 if LibrariesReady then Exit;
 Poppler:=LoadLibrary('libpoppler-glib.so.8'); Cairo:=LoadLibrary('libcairo.so.2');
 GObject:=LoadLibrary('libgobject-2.0.so.0'); GLib:=LoadLibrary('libglib-2.0.so.0');
 if (Poppler=NilHandle) or (Cairo=NilHandle) or (GObject=NilHandle) or (GLib=NilHandle) then
 raise Exception.Create('Native PDF preview requires Cairo and libpoppler-glib8t64 (or libpoppler-glib8 on older systems).');
 Bind(NewDocument,Poppler,'poppler_document_new_from_data'); Bind(PageCount,Poppler,'poppler_document_get_n_pages');
 Bind(GetPage,Poppler,'poppler_document_get_page'); Bind(GetSize,Poppler,'poppler_page_get_size'); Bind(Render,Poppler,'poppler_page_render');
 Bind(Unref,GObject,'g_object_unref'); Bind(FreeError,GLib,'g_error_free');
 Bind(SurfaceCreate,Cairo,'cairo_image_surface_create'); Bind(SurfaceDestroy,Cairo,'cairo_surface_destroy'); Bind(SurfaceStatus,Cairo,'cairo_surface_status');
 Bind(ContextCreate,Cairo,'cairo_create'); Bind(ContextDestroy,Cairo,'cairo_destroy'); Bind(Scale,Cairo,'cairo_scale');
 Bind(SetRGB,Cairo,'cairo_set_source_rgb'); Bind(Paint,Cairo,'cairo_paint'); Bind(WritePNG,Cairo,'cairo_surface_write_to_png');
 LibrariesReady:=True;
 finally LeaveCriticalSection(LibraryLock) end;
end;
constructor TPDFPreview.Create(const FileName:string);
var Data:TMemoryStream; Error:Pointer; Message:string;
begin
 inherited Create; LoadLibraries; Data:=TMemoryStream.Create; FData:=Data; Error:=nil;
 try
 Data.LoadFromFile(FileName); if Data.Size>High(LongInt) then raise Exception.Create('The PDF is too large for the preview library.');
 FDocument:=NewDocument(Data.Memory,Data.Size,nil,@Error);
 if FDocument=nil then begin
 Message:='Could not open the preview PDF.';
 if Error<>nil then Message:=PGError(Error)^.Message;
 raise Exception.Create(Message);
 end;
 finally if Error<>nil then FreeError(Error) end;
end;
destructor TPDFPreview.Destroy;
begin if FDocument<>nil then Unref(FDocument); FData.Free; inherited end;
function TPDFPreview.Sizes:TPDFPageSizes;
var I:Integer; Page:Pointer;
begin
 Result:=nil; SetLength(Result,PageCount(FDocument));
 for I:=0 to High(Result) do begin Page:=GetPage(FDocument,I); try GetSize(Page,@Result[I].Width,@Result[I].Height) finally Unref(Page) end end;
end;
procedure TPDFPreview.RenderPage(Page,DPI:Integer; const FileName:string);
var P,Surface,Context:Pointer; W,H:Double; X,Y:Integer;
begin
 if (Page<1) or (Page>PageCount(FDocument)) then raise Exception.Create('Preview page out of range.');
 if (DPI<36) or (DPI>288) then raise Exception.Create('Preview resolution out of range.');
 P:=GetPage(FDocument,Page-1);
 try
 GetSize(P,@W,@H); X:=Max(1,Ceil(W*DPI/72)); Y:=Max(1,Ceil(H*DPI/72));
 Surface:=SurfaceCreate(0,X,Y);
 try
 if SurfaceStatus(Surface)<>0 then raise Exception.Create('Not enough memory for this preview resolution.');
 Context:=ContextCreate(Surface);
 try SetRGB(Context,1,1,1); Paint(Context); Scale(Context,DPI/72,DPI/72); Render(P,Context) finally ContextDestroy(Context) end;
 if WritePNG(Surface,PChar(FileName))<>0 then raise Exception.Create('Could not save the preview page.');
 finally SurfaceDestroy(Surface) end;
 finally Unref(P) end;
end;
initialization
 InitCriticalSection(LibraryLock);
finalization
 DoneCriticalSection(LibraryLock);
end.
