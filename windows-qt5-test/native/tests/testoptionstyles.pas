program TestOptionStyles;
{$mode objfpc}{$H+}
uses SysUtils,Classes,DocumentOptions,OptionStyles;
var O,R:TDocumentOptions; L,N,P:TStringList; Path:string; Failed:Boolean;
begin
 O:=DefaultDocumentOptions; O.MarginLeft:=27; O.HeaderLines[0]:='Style header';
 Path:=SaveStyle('Test style',O); L:=TStringList.Create; N:=TStringList.Create; P:=TStringList.Create;
 try
 L.LoadFromFile(Path); R:=ReadDocumentOptions(L.Text); if (R.MarginLeft<>27) or (R.HeaderLines[0]<>'Style header') then raise Exception.Create('Round trip');
 Failed:=False; try SaveStyle('Test style',O) except Failed:=True end; if not Failed then raise Exception.Create('Collision overwritten');
 O.MarginLeft:=29; SaveStyle('Test style',O,Path); L.LoadFromFile(Path); if ReadDocumentOptions(L.Text).MarginLeft<>29 then raise Exception.Create('Update');
 RenameStyle(Path,'Renamed style'); ListStyles(N,P); if N.Count<>1 then raise Exception.Create('Rename/list'); Path:=P[0];
 Failed:=False; try SaveStyle('../outside',O) except Failed:=True end; if not Failed then raise Exception.Create('Traversal accepted');
 DeleteStyle(Path); ListStyles(N,P); if N.Count<>0 then raise Exception.Create('Delete');
 WriteLn('Style text persistence, create/load/update/rename/delete, collisions and path checks passed');
 finally L.Free; N.Free; P.Free end;
end.
