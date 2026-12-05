unit ClipboardImages;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Graphics;
function SuggestedImageName:string;
function ImageFilePath(const Folder,Name:string):string;
function SaveClipboardImage(const Folder:string; Source:TPicture=nil; const Name:string=''):string;
implementation
uses Clipbrd;
function SuggestedImageName:string;
var ID:TGUID;
begin if CreateGUID(ID)<>0 then raise Exception.Create('Could not generate an image filename.'); Result:='image-'+LowerCase(Copy(GUIDToString(ID),2,36))+'.png' end;
function ImageFilePath(const Folder,Name:string):string;
var I:Integer;
begin
 if (Name='') or (ExtractFileName(Name)<>Name) or (LowerCase(ExtractFileExt(Name))<>'.png') then raise Exception.Create('Enter a PNG filename in the current folder.');
 for I:=1 to Length(Name) do if Name[I] in [#0..#31,'/','\','(',')','[',']','"','*','?',':','<','>','|'] then raise Exception.Create('The image filename contains an unsupported character.');
 Result:=IncludeTrailingPathDelimiter(Folder)+Name;
 if FileExists(Result) or DirectoryExists(Result) then raise Exception.Create('A file with this name already exists.');
end;
function SaveClipboardImage(const Folder:string; Source:TPicture; const Name:string):string;
var Picture:TPicture; PNG:TPortableNetworkGraphic; FileName:string;
begin
 if not DirectoryExists(Folder) then raise Exception.Create('Image folder not found: '+Folder);
 if (Source=nil) and not Clipboard.HasPictureFormat then raise Exception.Create('The clipboard does not contain an image. Copy an image and try again.');
 Picture:=TPicture.Create; PNG:=TPortableNetworkGraphic.Create;
 try
 if Source=nil then Picture.Assign(Clipboard) else Picture.Assign(Source);
 if (Picture.Graphic=nil) or Picture.Graphic.Empty then raise Exception.Create('The clipboard image could not be read.');
 PNG.Assign(Picture.Graphic);
 if Name='' then begin repeat FileName:=SuggestedImageName; Result:=IncludeTrailingPathDelimiter(Folder)+FileName until not FileExists(Result) end
 else Result:=ImageFilePath(Folder,Name);
 try PNG.SaveToFile(Result) except if FileExists(Result) then DeleteFile(Result); raise end;
 finally PNG.Free; Picture.Free end;
end;
end.
