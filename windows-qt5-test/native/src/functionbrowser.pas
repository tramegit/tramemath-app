unit FunctionBrowser;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,ExtCtrls,StdCtrls,ComCtrls,Buttons,FunctionLibrary;
type
 TFunctionInsertEvent=procedure(Sender:TObject; Entry:TFunctionEntry) of object;
 TFunctionBrowser=class(TPanel)
 private
  Catalog:TFunctionCatalog; Search:TEdit; Description:TLabel; InsertButton,OpenButton:TSpeedButton;
  procedure SearchChanged(Sender:TObject);
  procedure SelectionChanged(Sender:TObject);
  procedure Selected(Sender:TObject; Node:TTreeNode);
  procedure InsertSelected(Sender:TObject);
  procedure AddClicked(Sender:TObject);
  procedure OpenSelected(Sender:TObject);
  procedure RefreshClicked(Sender:TObject);
  procedure TreeKey(Sender:TObject; var Key:Word; Shift:TShiftState);
  procedure FillTree(const SelectedName:string='');
  function CategoryNode(const Category:string):TTreeNode;
  function SelectedCategory:string;
  procedure NewCategory(Sender:TObject);
 public
  Tree:TTreeView; OnInsert,OnOpen:TFunctionInsertEvent; OnAdd:TNotifyEvent;
  constructor Create(AOwner:TComponent); override;
  destructor Destroy; override;
  procedure RefreshIcons;
  procedure Refresh(const SelectedName:string='');
  property Functions:TFunctionCatalog read Catalog;
  function UserCategoryFolder:string;
 end;
implementation
uses Graphics,LCLType,UIIcons,StrUtils,LazUTF8,Dialogs,WorkspaceFiles;
constructor TFunctionBrowser.Create(AOwner:TComponent);
var Bar,SearchBar:TPanel; Heading:TLabel; B:TSpeedButton;
 procedure Button(const Name,Hint:string; X,Kind:Integer; Handler:TNotifyEvent);
 begin
 B:=TSpeedButton.Create(Self); B.Parent:=Bar; B.Name:=Name; B.Tag:=Kind; B.SetBounds(X,3,29,30); B.Caption:=''; B.Flat:=True;
 B.Hint:=Hint; B.AccessibleName:=Hint; B.ShowHint:=True; DrawAppIcon(B.Glyph,Kind,20); B.OnClick:=Handler;
 end;
begin
 inherited; Name:='FunctionBrowser'; Width:=250; BevelOuter:=bvNone; Constraints.MinHeight:=260; Catalog:=TFunctionCatalog.Create;
 Bar:=TPanel.Create(Self); Bar.Parent:=Self; Bar.Align:=alTop; Bar.Height:=36; Bar.BevelOuter:=bvNone;
 Heading:=TLabel.Create(Self); Heading.Parent:=Bar; Heading.SetBounds(7,10,65,22); Heading.Caption:='Functions'; Heading.Font.Style:=[fsBold];
 Button('OpenFunction','Open the selected user function in the editor',78,10,@OpenSelected); OpenButton:=B; OpenButton.Enabled:=False;
 Button('NewFunctionCategory','Create a user function subcategory',111,13,@NewCategory);
 Button('InsertFunction','Insert the selected function or constant',144,11,@InsertSelected); InsertButton:=B; InsertButton.Enabled:=False;
 Button('AddUserFunction','Save the function on the current editor line',177,1,@AddClicked);
 Button('RefreshFunctions','Reload function library',210,16,@RefreshClicked);
 SearchBar:=TPanel.Create(Self); SearchBar.Parent:=Self; SearchBar.Align:=alTop; SearchBar.Top:=36; SearchBar.Height:=34; SearchBar.BevelOuter:=bvNone;
 Heading:=TLabel.Create(Self); Heading.Parent:=SearchBar; Heading.SetBounds(7,10,44,20); Heading.Caption:='Search';
 Search:=TEdit.Create(Self); Search.Name:='FunctionSearch'; Search.Text:=''; Search.Parent:=SearchBar; Search.Align:=alClient; Search.BorderSpacing.Around:=4; Search.BorderSpacing.Left:=54;
 Search.TextHint:='Search functions or descriptions'; Search.Hint:='Filter by function name, signature, category or description'; Search.ShowHint:=True; Search.OnChange:=@SearchChanged;
 Description:=TLabel.Create(Self); Description.Name:='FunctionDescription'; Description.Parent:=Self; Description.Align:=alBottom; Description.AutoSize:=False; Description.Height:=120; Description.WordWrap:=True;
 Description.BorderSpacing.Around:=7; Description.Caption:='Select a function to read its description.';
 Tree:=TTreeView.Create(Self); Tree.Name:='FunctionTree'; Tree.Parent:=Self; Tree.Align:=alClient; Tree.BorderStyle:=bsNone; Tree.ReadOnly:=True; Tree.HideSelection:=False;
 Tree.OnSelectionChanged:=@SelectionChanged; Tree.OnDblClick:=@InsertSelected; Tree.OnKeyDown:=@TreeKey;
 Refresh;
end;
procedure TFunctionBrowser.RefreshIcons;
var I:Integer; B:TSpeedButton;
begin
 for I:=0 to ComponentCount-1 do if Components[I] is TSpeedButton then begin
  B:=TSpeedButton(Components[I]); DrawAppIcon(B.Glyph,B.Tag,20);
 end;
end;
destructor TFunctionBrowser.Destroy;
begin Tree.OnSelectionChanged:=nil; Tree.OnChange:=nil; Tree.OnDblClick:=nil; Tree.Items.Clear; Catalog.Free; inherited end;
procedure TFunctionBrowser.FillTree(const SelectedName:string);
var I:Integer; E:TFunctionEntry; Root,Node,Chosen,Ancestor:TTreeNode; Query:string;
begin
 Tree.Items.BeginUpdate;
 try
 Tree.Items.Clear; Chosen:=nil; Query:=UTF8LowerCase(Trim(Search.Text));
 if Query='' then for I:=0 to Catalog.Categories.Count-1 do CategoryNode(Catalog.Categories[I]);
 for I:=0 to Catalog.Entries.Count-1 do begin
 E:=TFunctionEntry(Catalog.Entries[I]);
 if (Query<>'') and (Pos(Query,UTF8LowerCase(E.Name+' '+E.Signature+' '+E.Category+' '+E.Description))=0) then Continue;
 Root:=CategoryNode(E.Category);
 Node:=Tree.Items.AddChild(Root,E.Signature); Node.Data:=E;
 if E.Name=SelectedName then Chosen:=Node;
 if (Query<>'') or E.IsUser then begin Ancestor:=Root; while Ancestor<>nil do begin Ancestor.Expand(False); Ancestor:=Ancestor.Parent end end;
 end;
 if Chosen<>nil then begin Chosen.Parent.Expand(False); Tree.Selected:=Chosen; Chosen.MakeVisible end;
 if (Query<>'') and (Chosen=nil) and (Tree.Items.GetFirstNode<>nil) then Tree.Selected:=Tree.Items.GetFirstNode.GetFirstChild;
 finally Tree.Items.EndUpdate end;
 if (Tree.Items.Count=0) and (Query<>'') then Description.Caption:='No functions match the search.'
 else if Tree.Selected=nil then begin
 Description.Caption:='Select a function to read its description.';
 if Catalog.Errors.Count>0 then Description.Caption:='Library file error: '+Catalog.Errors[0];
 end;
 InsertButton.Enabled:=(Tree.Selected<>nil) and (Tree.Selected.Data<>nil); Selected(Self,Tree.Selected);
end;
function TFunctionBrowser.CategoryNode(const Category:string):TTreeNode;
var Parts:TStringList; I:Integer; ParentNode,Node:TTreeNode;
begin
 Parts:=TStringList.Create; ParentNode:=nil;
 try
 Parts.StrictDelimiter:=True; Parts.Delimiter:='/'; Parts.DelimitedText:=Category;
 for I:=0 to Parts.Count-1 do begin
 if ParentNode=nil then Node:=Tree.Items.GetFirstNode else Node:=ParentNode.GetFirstChild;
 while (Node<>nil) and ((Node.Data<>nil) or (Node.Text<>Parts[I])) do Node:=Node.GetNextSibling;
 if Node=nil then Node:=Tree.Items.AddChild(ParentNode,Parts[I]); ParentNode:=Node;
 end;
 Result:=ParentNode;
 finally Parts.Free end;
end;
function TFunctionBrowser.SelectedCategory:string;
var Node:TTreeNode;
begin
 Result:=''; Node:=Tree.Selected;
 if (Node<>nil) and (Node.Data<>nil) then Node:=Node.Parent;
 while Node<>nil do begin if Result='' then Result:=Node.Text else Result:=Node.Text+'/'+Result; Node:=Node.Parent end;
 if not ((Result='User functions') or StartsStr('User functions/',Result)) then Result:='User functions';
end;
function TFunctionBrowser.UserCategoryFolder:string;
var Relative:string;
begin
 Relative:=Copy(SelectedCategory,Length('User functions')+1,MaxInt);
 Result:=ExcludeTrailingPathDelimiter(PersonalFunctionsDirectory)+Relative;
end;
procedure TFunctionBrowser.NewCategory(Sender:TObject);
var Folder,CategoryName,Category:string; Node:TTreeNode;
begin
 try
 Category:=SelectedCategory; Folder:=UserCategoryFolder; CategoryName:='';
 if not InputQuery('New function subcategory','Subcategory name:',CategoryName) then Exit;
 if not ForceDirectories(Folder) then raise Exception.Create('Could not create the user function folder.');
 Folder:=NewWorkspaceFolderPath(Folder,Trim(CategoryName)); if not CreateDir(Folder) then raise Exception.Create('Could not create the subcategory.');
 Refresh; Node:=CategoryNode(Category+'/'+Trim(CategoryName)); Tree.Selected:=Node; Node.MakeVisible;
 except on E:Exception do MessageDlg('Could not create function subcategory: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TFunctionBrowser.Refresh(const SelectedName:string);
begin Tree.Items.Clear; Catalog.Reload(SystemFunctionsDirectory,PersonalFunctionsDirectory); if SelectedName<>'' then Search.Text:=''; FillTree(SelectedName) end;
procedure TFunctionBrowser.SearchChanged(Sender:TObject);
begin FillTree end;
procedure TFunctionBrowser.SelectionChanged(Sender:TObject);
begin Selected(Sender,Tree.Selected) end;
procedure TFunctionBrowser.Selected(Sender:TObject; Node:TTreeNode);
var E:TFunctionEntry;
begin
 InsertButton.Enabled:=(Node<>nil) and (Node.Data<>nil); OpenButton.Enabled:=False;
 if not InsertButton.Enabled then begin Description.Caption:='Select a function to read its description.'; Exit end;
 E:=TFunctionEntry(Node.Data); OpenButton.Enabled:=E.IsUser and FileExists(E.FileName); Description.Caption:=E.Signature+LineEnding+E.Description;
 Description.Hint:=Description.Caption; if E.FileName<>'' then Description.Hint:=Description.Hint+LineEnding+E.FileName; Description.ShowHint:=True;
end;
procedure TFunctionBrowser.InsertSelected(Sender:TObject);
begin if (Tree.Selected<>nil) and (Tree.Selected.Data<>nil) and Assigned(OnInsert) then OnInsert(Self,TFunctionEntry(Tree.Selected.Data)) end;
procedure TFunctionBrowser.OpenSelected(Sender:TObject);
var E:TFunctionEntry;
begin
 if (Tree.Selected=nil) or (Tree.Selected.Data=nil) then Exit;
 E:=TFunctionEntry(Tree.Selected.Data);
 if E.IsUser and FileExists(E.FileName) and Assigned(OnOpen) then OnOpen(Self,E);
end;
procedure TFunctionBrowser.AddClicked(Sender:TObject);
begin if Assigned(OnAdd) then OnAdd(Self) end;
procedure TFunctionBrowser.RefreshClicked(Sender:TObject);
begin Refresh end;
procedure TFunctionBrowser.TreeKey(Sender:TObject; var Key:Word; Shift:TShiftState);
begin if Key=VK_RETURN then begin InsertSelected(Sender); Key:=0 end end;
end.
