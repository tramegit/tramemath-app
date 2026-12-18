unit PlotDataDialog;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,Graphics,StdCtrls,ExtCtrls,Grids,Spin,PlotWorkspace;
type
 TPlotDataDialog=class(TForm)
 private
  Kind:TComboBox; RowsEdit,ColsEdit:TSpinEdit; Grid:TStringGrid;
  NameEdit,UnitsEdit,DescriptionEdit,StartEdit,EndEdit,CountEdit,ParamsEdit,FormulaEdit:TEdit;
  ErrorLabel:TLabel; Pages:TNotebook; AcceptButton,CancelButton:TButton;
  procedure FooterResized(Sender:TObject); procedure FieldsResized(Sender:TObject);
  procedure ResizeGrid(Sender:TObject); procedure TypeChanged(Sender:TObject); procedure Accept(Sender:TObject);
 public Definition,VariableName:string; ExistingNames:TStringList; ShowDefinition:TCheckBox;
  constructor Create(AOwner:TComponent); override;
  destructor Destroy; override;
  procedure LoadDefinition(const Source:string);
  procedure LoadVariable(V:TPlotVariable);
 end;
implementation
uses CalcCore,Math,StrUtils;
constructor TPlotDataDialog.Create(AOwner:TComponent);
var TopPanel,Bottom:TPanel; L:TLabel; B:TButton; Tab:TPage;
 function Field(const Caption:string; Y:Integer; Parent:TWinControl):TEdit;
 begin L:=TLabel.Create(Self); L.Parent:=Parent; L.Caption:=Caption; L.AutoSize:=False; L.SetBounds(16,Y+4,132,24); Result:=TEdit.Create(Self); Result.Parent:=Parent; Result.SetBounds(156,Y,440,28); Result.Tag:=731; L.FocusControl:=Result; Parent.OnResize:=@FieldsResized end;
begin
 inherited CreateNew(AOwner); ExistingNames:=TStringList.Create; ExistingNames.CaseSensitive:=True; Caption:='Create Worksheet Data'; Font.Name:='DejaVu Sans'; Font.Size:=10; Position:=poOwnerFormCenter; Width:=660; Height:=600; Constraints.MinWidth:=620; Constraints.MinHeight:=520;
 TopPanel:=TPanel.Create(Self); TopPanel.Parent:=Self; TopPanel.Align:=alTop; TopPanel.Height:=160; TopPanel.Caption:=''; TopPanel.BevelOuter:=bvNone;
 NameEdit:=Field('Name',12,TopPanel); UnitsEdit:=Field('Units (optional)',46,TopPanel); DescriptionEdit:=Field('Description',80,TopPanel);
 Kind:=TComboBox.Create(Self); Kind.Parent:=TopPanel; Kind.SetBounds(156,114,300,28); Kind.Tag:=731; L:=TLabel.Create(Self); L.Parent:=TopPanel; L.Caption:='Data type'; L.SetBounds(16,118,132,24); L.FocusControl:=Kind; Kind.Style:=csDropDownList; Kind.Items.Add('Vector / matrix'); Kind.Items.Add('Sequence (linspace)'); Kind.Items.Add('Anonymous function'); Kind.ItemIndex:=0; Kind.OnChange:=@TypeChanged;
 Bottom:=TPanel.Create(Self); Bottom.Parent:=Self; Bottom.Align:=alBottom; Bottom.Height:=146; Bottom.Caption:=''; Bottom.BevelOuter:=bvNone;
 ShowDefinition:=TCheckBox.Create(Self); ShowDefinition.Parent:=Bottom; ShowDefinition.SetBounds(12,5,500,25); ShowDefinition.Caption:='Show data definition in report';
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Bottom; ErrorLabel.SetBounds(12,33,600,30); ErrorLabel.Font.Color:=clMaroon; ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True;
 B:=TButton.Create(Self); B.Parent:=Bottom; B.Caption:='Create Data'; B.Name:='DataAccept'; B.SetBounds(360,100,150,32); AcceptButton:=B; B.Default:=True; B.OnClick:=@Accept;
 B:=TButton.Create(Self); B.Parent:=Bottom; B.Caption:='Cancel'; B.Name:='DataCancel'; B.SetBounds(520,100,110,32); CancelButton:=B; B.Cancel:=True; B.ModalResult:=mrCancel; Bottom.OnResize:=@FooterResized;
 L:=TLabel.Create(Self); L.Parent:=Bottom; L.AutoSize:=False; L.WordWrap:=True; L.SetBounds(16,64,600,34); L.Caption:='Changes are staged in the Plot Editor. Use Apply there to update the worksheet.';
 Pages:=TNotebook.Create(Self); Pages.Parent:=Self; Pages.Align:=alClient; Pages.BorderSpacing.Left:=16; Pages.BorderSpacing.Right:=16; Pages.Pages.Add('Grid'); Pages.Pages.Add('Sequence'); Pages.Pages.Add('Function');
 Tab:=TPage(Pages.Pages.Objects[0]);
 TopPanel:=TPanel.Create(Self); TopPanel.Parent:=Tab; TopPanel.Align:=alTop; TopPanel.Height:=48; TopPanel.Caption:=''; TopPanel.BevelOuter:=bvNone;
 L:=TLabel.Create(Self); L.Parent:=TopPanel; L.Caption:='Rows'; L.SetBounds(12,12,45,20);
 RowsEdit:=TSpinEdit.Create(Self); RowsEdit.Parent:=TopPanel; RowsEdit.SetBounds(65,7,90,28); RowsEdit.MinValue:=1; RowsEdit.MaxValue:=200; RowsEdit.Value:=1; RowsEdit.OnChange:=@ResizeGrid;
 L:=TLabel.Create(Self); L.Parent:=TopPanel; L.Caption:='Columns'; L.SetBounds(170,12,70,20);
 ColsEdit:=TSpinEdit.Create(Self); ColsEdit.Parent:=TopPanel; ColsEdit.SetBounds(250,7,90,28); ColsEdit.MinValue:=1; ColsEdit.MaxValue:=200; ColsEdit.Value:=3; ColsEdit.OnChange:=@ResizeGrid;
 Grid:=TStringGrid.Create(Self); Grid.Parent:=Tab; Grid.Align:=alClient; Grid.Options:=Grid.Options+[goEditing,goColSizing,goRowSizing]; Grid.DefaultColWidth:=100; ResizeGrid(nil);
 Tab:=TPage(Pages.Pages.Objects[1]); StartEdit:=Field('Start',16,Tab); EndEdit:=Field('End',56,Tab); CountEdit:=Field('Sample count',96,Tab); StartEdit.Text:='0'; EndEdit.Text:='10'; CountEdit.Text:='101';
 Tab:=TPage(Pages.Pages.Objects[2]); ParamsEdit:=Field('Parameters',16,Tab); FormulaEdit:=Field('Expression',56,Tab); ParamsEdit.Text:='x'; FormulaEdit.Text:='sin(x)';
 NameEdit.Name:='DataName'; UnitsEdit.Name:='DataUnit'; DescriptionEdit.Name:='DataDescription'; UnitsEdit.Text:=''; DescriptionEdit.Text:=''; Grid.Name:='DataGrid'; RowsEdit.Name:='DataRows'; ColsEdit.Name:='DataColumns'; Kind.Name:='DataKind'; ParamsEdit.Name:='FunctionParameters'; FormulaEdit.Name:='FunctionExpression'; NameEdit.Text:='data'; Pages.PageIndex:=0; FieldsResized(NameEdit.Parent); FooterResized(Bottom);
end;
procedure TPlotDataDialog.FieldsResized(Sender:TObject);
var P:TWinControl; I:Integer;
begin P:=TWinControl(Sender); for I:=0 to P.ControlCount-1 do if P.Controls[I].Tag=731 then P.Controls[I].Width:=Max(100,P.ClientWidth-P.Controls[I].Left-16) end;
procedure TPlotDataDialog.FooterResized(Sender:TObject);
var P:TWinControl; I:Integer;
begin
 if (AcceptButton=nil) or (CancelButton=nil) then Exit; P:=TWinControl(Sender);
 CancelButton.SetBounds(P.ClientWidth-126,104,110,32); AcceptButton.SetBounds(CancelButton.Left-162,104,150,32);
 for I:=0 to P.ControlCount-1 do if P.Controls[I] is TLabel then P.Controls[I].Width:=P.ClientWidth-P.Controls[I].Left-16;
end;
destructor TPlotDataDialog.Destroy;
begin ExistingNames.Free; inherited end;
procedure TPlotDataDialog.ResizeGrid(Sender:TObject);
var I:Integer;
begin if Grid=nil then Exit; Grid.ColCount:=ColsEdit.Value+1; Grid.RowCount:=RowsEdit.Value+1; Grid.FixedRows:=1; Grid.FixedCols:=1;
 for I:=1 to Grid.ColCount-1 do Grid.Cells[I,0]:=IntToStr(I); for I:=1 to Grid.RowCount-1 do Grid.Cells[0,I]:=IntToStr(I) end;
procedure TPlotDataDialog.TypeChanged(Sender:TObject);
begin Pages.PageIndex:=Kind.ItemIndex; UnitsEdit.Enabled:=Kind.ItemIndex<>2 end;
procedure TPlotDataDialog.LoadVariable(V:TPlotVariable);
var I,J,R,C:Integer;
begin
 Caption:='Edit Worksheet Data'; AcceptButton.Caption:='Save Changes'; NameEdit.Text:=V.Name; NameEdit.ReadOnly:=True; UnitsEdit.Text:=V.Units; DescriptionEdit.Text:=V.Description;
 if V.IsFunction then begin Kind.ItemIndex:=2; TypeChanged(nil); Exit end;
 R:=1; C:=1; if V.Value.IsVector then begin R:=V.Value.Rows; C:=V.Value.Cols end;
 if (R>200) or (C>200) then raise Exception.Create('Grid editor limit is 200 rows and 200 columns');
 RowsEdit.Value:=Max(1,R); ColsEdit.Value:=Max(1,C); ResizeGrid(nil);
 for I:=1 to R do for J:=1 to C do if V.Value.IsVector then Grid.Cells[J,I]:=QuantityText(V.Value.Items[(I-1)*C+J-1],V.Scale) else Grid.Cells[J,I]:=QuantityText(V.Value,V.Scale);
end;
procedure TPlotDataDialog.LoadDefinition(const Source:string);
var I,J:Integer; Body:string;
begin
 ShowDefinition.Checked:=not EndsStr(';',Trim(Source)); I:=Pos('@(',Source); if I=0 then Exit; J:=PosEx(')',Source,I+2); if J=0 then Exit;
 ParamsEdit.Text:=Copy(Source,I+2,J-I-2); Body:=Trim(Copy(Source,J+1,MaxInt)); I:=Pos('%',Body); if I>0 then Body:=Trim(Copy(Body,1,I-1)); if EndsStr(';',Body) then Delete(Body,Length(Body),1); FormulaEdit.Text:=Body;
end;
procedure TPlotDataDialog.Accept(Sender:TObject);
var I,J,K,Last:Integer; Expr,CellText,Chunk,Annotation,Statements:string; Validator:TCalcEngine;
begin
 try
 Grid.EditorMode:=False;
 VariableName:=Trim(NameEdit.Text); if not NameEdit.ReadOnly and (ExistingNames.IndexOf(VariableName)>=0) then raise Exception.Create('This variable exists. Choose another name or use Edit Definition.'); Validator:=TCalcEngine.Create; try if Kind.ItemIndex=2 then Validator.Define(VariableName,Scalar(0)) else Validator.Define(VariableName,ArrayValue(1,1)) finally Validator.Free end;
 case Kind.ItemIndex of
 0:begin Expr:='['; for I:=1 to Grid.RowCount-1 do begin if I>1 then Expr+='; '; for J:=1 to Grid.ColCount-1 do begin if J>1 then Expr+=', '; CellText:=Trim(Grid.Cells[J,I]); if CellText='' then CellText:='0'; Expr+=CellText end end; Expr+=']' end;
 1:Expr:='linspace('+StartEdit.Text+', '+EndEdit.Text+', '+CountEdit.Text+')';
 2:Expr:='@('+ParamsEdit.Text+') '+FormulaEdit.Text;
 end;
 Annotation:='';
 if (Kind.ItemIndex<>2) and (Trim(UnitsEdit.Text)<>'') then Annotation:=' % '+Trim(UnitsEdit.Text)+' % '+DescriptionEdit.Text
 else if DescriptionEdit.Text<>'' then Annotation:=' % '+DescriptionEdit.Text;
 if (Kind.ItemIndex=0) and (Length(Expr)>3500) then begin
 Statements:='% @plot-data-begin '+VariableName+LineEnding+VariableName+' = zeros('+IntToStr(Grid.RowCount-1)+', '+IntToStr(Grid.ColCount-1)+')'+Annotation+';'+LineEnding;
 for I:=1 to Grid.RowCount-1 do begin J:=1;
 while J<Grid.ColCount do begin
 K:=J; Chunk:='';
 while J<Grid.ColCount do begin
 CellText:=Trim(Grid.Cells[J,I]); if CellText='' then CellText:='0'; if Length(CellText)>3000 then raise Exception.Create('A cell expression must not exceed 3000 characters');
 if (Chunk<>'') and (Length(Chunk)+Length(CellText)>3000) then Break;
 if Chunk<>'' then Chunk+=', '; Chunk+=CellText; Inc(J);
 end;
 Last:=J-1; Statements+=VariableName+'('+IntToStr(I)+', '+IntToStr(K)+':'+IntToStr(Last)+') = ['+Chunk+']'+Annotation+';'+LineEnding;
 end;
 end;
 if ShowDefinition.Checked then Statements+=VariableName+Annotation+LineEnding;
 Statements+='% @plot-data-end '+VariableName+LineEnding; Definition:=TrimRight(Statements);
 end else begin Definition:=VariableName+' = '+Expr+Annotation; if not ShowDefinition.Checked then Definition+=';' end;
 ModalResult:=mrOK;
 except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
end.
