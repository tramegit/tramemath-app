unit OfficePackage;
{$mode objfpc}{$H+}
interface
uses DocumentOptions,CalcMetadata;
procedure FormatOfficePackage(const Archive,Directory,SourceFile,Assets:string; const Options:TDocumentOptions; const Metadata:TDocumentMetadata; Landscape:Boolean);
implementation
uses Classes,SysUtils,StrUtils,Math,DOM,XMLRead,XMLWrite,Zipper,ZStream,FPImage,FPReadPNG,FPReadJPEG,OfficeMarkup;
procedure ReadOfficeXML(out Document:TXMLDocument; const FileName:string);
var Parser:TDOMParser; Input:TXMLInputSource; Stream:TFileStream;
begin
 Parser:=TDOMParser.Create; Stream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyWrite); Input:=TXMLInputSource.Create(Stream);
 try Parser.Options.PreserveWhitespace:=True; Parser.Parse(Input,Document)
 finally Input.Free; Stream.Free; Parser.Free end;
end;
function U(const S:string):UnicodeString;
begin Result:=UTF8Decode(S) end;
function First(Node:TDOMNode; const Name:string):TDOMElement;
var N:TDOMNode;
begin
 Result:=nil; if Node=nil then Exit; N:=Node.FirstChild;
 while N<>nil do begin if UTF8Encode(N.NodeName)=Name then Exit(TDOMElement(N)); N:=N.NextSibling end;
end;
function Ensure(D:TXMLDocument; Parent:TDOMNode; const Name:string):TDOMElement;
begin Result:=First(Parent,Name); if Result=nil then begin Result:=D.CreateElement(U(Name)); Parent.AppendChild(Result) end end;
procedure Attr(E:TDOMElement; const Name,Value:string);
begin E.SetAttribute(U(Name),U(Value)) end;
function X(const S:string):string;
begin Result:=StringReplace(StringReplace(StringReplace(StringReplace(S,'&','&amp;',[rfReplaceAll]),'<','&lt;',[rfReplaceAll]),'>','&gt;',[rfReplaceAll]),'"','&quot;',[rfReplaceAll]) end;
function N(Value:Double):string;
var F:TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStr(Value,F) end;
procedure SaveText(const Path,Text:string);
var L:TStringList;
begin ForceDirectories(ExtractFilePath(Path)); L:=TStringList.Create; try L.Text:=Text; L.SaveToFile(Path) finally L.Free end end;
procedure CopyBytes(const Source,Target:string);
var A,B:TFileStream;
begin ForceDirectories(ExtractFilePath(Target)); A:=TFileStream.Create(Source,fmOpenRead or fmShareDenyWrite); try B:=TFileStream.Create(Target,fmCreate); try B.CopyFrom(A,0) finally B.Free end finally A.Free end end;
procedure ZipFolder(const Directory,Archive:string; ODT:Boolean);
var Z:TZipper;
 procedure Add(const Folder,Relative:string);
 var R:TSearchRec; Name:string;
 begin
 if FindFirst(IncludeTrailingPathDelimiter(Folder)+'*',faAnyFile,R)=0 then try repeat
 if (R.Name='.') or (R.Name='..') then Continue;
 Name:=Relative+R.Name;
 if (R.Attr and faDirectory)<>0 then Add(IncludeTrailingPathDelimiter(Folder)+R.Name,Name+'/')
 else if not (ODT and (Name='mimetype')) then Z.Entries.AddFileEntry(IncludeTrailingPathDelimiter(Folder)+R.Name,Name);
 until FindNext(R)<>0 finally FindClose(R) end;
 end;
begin
 Z:=TZipper.Create;
 try Z.FileName:=Archive;
 if ODT then Z.Entries.AddFileEntry(IncludeTrailingPathDelimiter(Directory)+'mimetype','mimetype').CompressionLevel:=clNone;
 Add(Directory,''); Z.ZipAllFiles;
 finally Z.Free end;
end;
procedure FormatOfficePackage(const Archive,Directory,SourceFile,Assets:string; const Options:TDocumentOptions; const Metadata:TDocumentMetadata; Landscape:Boolean);
const ImageAlignments:array[0..2] of string=('left','center','right');
 SectionOrder:array[0..21]of string=('w:headerReference','w:footerReference','w:footnotePr','w:endnotePr','w:type','w:pgSz','w:pgMar','w:paperSrc','w:pgBorders','w:lnNumType','w:pgNumType','w:cols','w:formProt','w:vAlign','w:noEndnote','w:titlePg','w:textDirection','w:bidi','w:rtlGutter','w:docGrid','w:printerSettings','w:sectPrChange');
var Unzip:TUnZipper; D,Styles,Relations,Types,Settings:TXMLDocument; E,P,Part,Master,FontDecl:TDOMElement;
 Anchor,NextAnchor:TDOMNode; Nodes:TDOMNodeList; I,J:Integer; Base,Logo,Header,Footer,Picture,Drawing,Props,Layout,Target,Name:string;
 CodeFont:TFontOptions; GridTotal,GridScale:Double;
 W,H,Ratio,PageWidth,PageHeight,TopMargin,BottomMargin:Double; Img:TFPMemoryImage;
 function WordFont(const F:TFontOptions):string;
 begin Result:='<w:rPr><w:rFonts w:ascii="'+X(F.Font)+'" w:hAnsi="'+X(F.Font)+'"/><w:sz w:val="'+IntToStr(Round(F.Size*2))+'"/><w:color w:val="'+Copy(F.Color,2,6)+'"/></w:rPr>' end;
 function WordText(const Text:string; const F:TFontOptions):string;
 begin Result:='<w:p><w:r>'+WordFont(F)+'<w:t xml:space="preserve">'+X(Text)+'</w:t></w:r></w:p>' end;
 procedure Relationship(const ID,Kind,Destination:string);
 begin E:=Relations.CreateElement('Relationship'); Attr(E,'Id',ID); Attr(E,'Type','http://schemas.openxmlformats.org/officeDocument/2006/relationships/'+Kind); Attr(E,'Target',Destination); Relations.DocumentElement.AppendChild(E) end;
 procedure ContentType(const PartName,Kind:string);
 begin E:=Types.CreateElement('Override'); Attr(E,'PartName',PartName); Attr(E,'ContentType',Kind); Types.DocumentElement.AppendChild(E) end;
 procedure WordStyle(const ID,DisplayName:string; const F:TFontOptions);
 var S,R:TDOMElement; List:TDOMNodeList; K:Integer;
 begin
 S:=nil; List:=Styles.GetElementsByTagName('w:style');
 try for K:=0 to List.Count-1 do if TDOMElement(List[K]).GetAttribute('w:styleId')=U(ID) then S:=TDOMElement(List[K]) finally List.Free end;
 if S=nil then begin S:=Styles.CreateElement('w:style'); Attr(S,'w:styleId',ID); Attr(S,'w:type','paragraph'); Styles.DocumentElement.AppendChild(S); Attr(Ensure(Styles,S,'w:name'),'w:val',DisplayName) end;
 if StartsStr('TMImage',ID) then Attr(Ensure(Styles,Ensure(Styles,S,'w:pPr'),'w:jc'),'w:val',Copy(ID,8,MaxInt));
 R:=Ensure(Styles,S,'w:rPr'); E:=Ensure(Styles,R,'w:rFonts');
 E.RemoveAttribute('w:asciiTheme'); E.RemoveAttribute('w:hAnsiTheme'); Attr(E,'w:ascii',F.Font); Attr(E,'w:hAnsi',F.Font);
 Attr(Ensure(Styles,R,'w:sz'),'w:val',IntToStr(Round(F.Size*2))); Attr(Ensure(Styles,R,'w:szCs'),'w:val',IntToStr(Round(F.Size*2))); E:=Ensure(Styles,R,'w:color'); E.RemoveAttribute('w:themeColor'); E.RemoveAttribute('w:themeShade'); E.RemoveAttribute('w:themeTint'); Attr(E,'w:val',Copy(F.Color,2,6));
 end;
 procedure ODTFont(const ID,DisplayName:string; const F:TFontOptions);
 var S,R:TDOMElement; K:Integer; List:TDOMNodeList;
 begin
 S:=nil; List:=Styles.GetElementsByTagName('style:style');
 try for K:=0 to List.Count-1 do if TDOMElement(List[K]).GetAttribute('style:name')=U(ID) then S:=TDOMElement(List[K]) finally List.Free end;
 if S=nil then begin S:=Styles.CreateElement('style:style'); Attr(S,'style:name',ID); Attr(S,'style:display-name',DisplayName); Attr(S,'style:family','paragraph'); Attr(S,'style:parent-style-name','Standard'); Ensure(Styles,Styles.DocumentElement,'office:styles').AppendChild(S) end;
 if StartsStr('TMImage',ID) then Attr(Ensure(Styles,S,'style:paragraph-properties'),'fo:text-align',Copy(ID,8,MaxInt));
 if ID='TMCode' then Attr(Ensure(Styles,S,'style:paragraph-properties'),'fo:background-color','#eeeeee');
 R:=Ensure(Styles,S,'style:text-properties'); Attr(R,'fo:font-family',F.Font); Attr(R,'fo:font-size',N(F.Size)+'pt'); Attr(R,'fo:color',F.Color); Attr(R,'style:font-name',F.Font);
 List:=FontDecl.GetElementsByTagName('style:font-face'); try for K:=0 to List.Count-1 do if TDOMElement(List[K]).GetAttribute('style:name')=U(F.Font) then Exit finally List.Free end; R:=Styles.CreateElement('style:font-face'); Attr(R,'style:name',F.Font); Attr(R,'svg:font-family',F.Font); FontDecl.AppendChild(R);
 end;
 procedure MetadataFile(const Path,RootName,CreatorName:string);
 var M:TXMLDocument; V:TDOMElement;
 begin
 ReadOfficeXML(M,Path);
 try V:=First(M.DocumentElement,RootName); if V=nil then V:=M.DocumentElement;
 E:=Ensure(M,V,'dc:title'); E.TextContent:=U(Metadata.Title); E:=Ensure(M,V,CreatorName); E.TextContent:=U(Metadata.Author);
 WriteXMLFile(M,Path);
 finally M.Free end;
 end;
begin
 Base:=IncludeTrailingPathDelimiter(Directory); ForceDirectories(Base); Unzip:=TUnZipper.Create;
 try Unzip.FileName:=Archive; Unzip.OutputPath:=Base; Unzip.UnZipAllFiles finally Unzip.Free end;
 PageWidth:=210; PageHeight:=297; if Landscape then begin PageWidth:=297; PageHeight:=210 end;
 Logo:=''; W:=0; H:=0;
 if Options.HeaderImage<>'' then begin
 Target:=ExpandFileName(ExtractFilePath(SourceFile)+Options.HeaderImage);
 if not StartsStr(IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(SourceFile))),Target) then raise Exception.Create('Header image is outside the document folder.');
 Logo:=RasterOfficeImage(Target,Assets,True); Img:=TFPMemoryImage.Create(0,0);
 try Img.LoadFromFile(Logo); Ratio:=Min(Options.HeaderImageWidth/Max(1,Img.Width),Options.HeaderImageHeight/Max(1,Img.Height)); W:=Img.Width*Ratio; H:=Img.Height*Ratio finally Img.Free end;
 end;
 TopMargin:=Options.MarginTop; BottomMargin:=Options.MarginBottom;
 if (Logo<>'') or (Options.HeaderLines[0]<>'') or (Options.HeaderLines[1]<>'') or (Options.HeaderLines[2]<>'') then TopMargin:=Max(TopMargin,Max(H,Options.Styles[dsHeader].Size*3*1.5*25.4/72)+10);
 if (Options.FooterLines[0]<>'') or (Options.FooterLines[1]<>'') then BottomMargin:=Max(BottomMargin,Options.Styles[dsFooter].Size*2*1.5*25.4/72+10);
 if LowerCase(ExtractFileExt(Archive))='.docx' then begin
 ReadOfficeXML(D,Base+'word/document.xml'); ReadOfficeXML(Styles,Base+'word/styles.xml'); ReadOfficeXML(Relations,Base+'word/_rels/document.xml.rels'); ReadOfficeXML(Types,Base+'[Content_Types].xml');
 try
 P:=First(First(D.DocumentElement,'w:body'),'w:sectPr');
 E:=Ensure(D,P,'w:pgSz'); Attr(E,'w:w',IntToStr(Round(PageWidth*1440/25.4))); Attr(E,'w:h',IntToStr(Round(PageHeight*1440/25.4))); if Landscape then Attr(E,'w:orient','landscape') else Attr(E,'w:orient','portrait');
 E:=Ensure(D,P,'w:pgMar'); Attr(E,'w:top',IntToStr(Round(TopMargin*1440/25.4))); Attr(E,'w:bottom',IntToStr(Round(BottomMargin*1440/25.4))); Attr(E,'w:left',IntToStr(Round(Options.MarginLeft*1440/25.4))); Attr(E,'w:right',IntToStr(Round(Options.MarginRight*1440/25.4))); Attr(E,'w:header','283'); Attr(E,'w:footer','283');
 if Metadata.CoverPage then begin Attr(Ensure(D,P,'w:titlePg'),'w:val','true'); SaveText(Base+'word/tm-first-header.xml','<w:hdr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:p/></w:hdr>'); SaveText(Base+'word/tm-first-footer.xml','<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:p/></w:ftr>'); Relationship('rIdTMFirstHeader','header','tm-first-header.xml'); Relationship('rIdTMFirstFooter','footer','tm-first-footer.xml'); ContentType('/word/tm-first-header.xml','application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml'); ContentType('/word/tm-first-footer.xml','application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml'); E:=D.CreateElement('w:headerReference'); Attr(E,'w:type','first'); Attr(E,'r:id','rIdTMFirstHeader'); P.InsertBefore(E,P.FirstChild); E:=D.CreateElement('w:footerReference'); Attr(E,'w:type','first'); Attr(E,'r:id','rIdTMFirstFooter'); P.InsertBefore(E,First(P,'w:pgSz')); end;
 Header:=''; for I:=0 to 2 do if Options.HeaderLines[I]<>'' then Header+=WordText(Options.HeaderLines[I],Options.Styles[dsHeader]);
 if Logo<>'' then begin
 CopyBytes(Logo,Base+'word/media/tm-header.png');
 Drawing:='<w:p><w:r><w:drawing><wp:inline><wp:extent cx="'+IntToStr(Round(W*36000))+'" cy="'+IntToStr(Round(H*36000))+'"/><wp:docPr id="9000" name="Header logo"/><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="0" name="Header logo"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="rIdTMLogo"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="'+IntToStr(Round(W*36000))+'" cy="'+IntToStr(Round(H*36000))+'"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>';
 if Options.HeaderImagePosition='center' then Drawing:=StringReplace(Drawing,'<w:p>','<w:p><w:pPr><w:jc w:val="center"/></w:pPr>',[]) else if Options.HeaderImagePosition='right' then Drawing:=StringReplace(Drawing,'<w:p>','<w:p><w:pPr><w:jc w:val="right"/></w:pPr>',[]);
 if Header='' then Header:='<w:p/>';
 if Options.HeaderImagePosition='right' then Header:='<w:tr><w:tc>'+Header+'</w:tc><w:tc>'+Drawing+'</w:tc></w:tr>'
 else if Options.HeaderImagePosition='center' then Header:='<w:tr><w:tc><w:p/></w:tc><w:tc>'+Drawing+'</w:tc><w:tc>'+Header+'</w:tc></w:tr>'
 else Header:='<w:tr><w:tc>'+Drawing+'</w:tc><w:tc>'+Header+'</w:tc></w:tr>';
 Layout:='<w:tblGrid>'; if Options.HeaderImagePosition='center' then begin Layout+='<w:gridCol w:w="'+IntToStr(Round((PageWidth-Options.MarginLeft-Options.MarginRight-Options.HeaderImageWidth-8)/2*1440/25.4))+'"/>'; Layout+='<w:gridCol w:w="'+IntToStr(Round((Options.HeaderImageWidth+8)*1440/25.4))+'"/><w:gridCol w:w="'+IntToStr(Round((PageWidth-Options.MarginLeft-Options.MarginRight-Options.HeaderImageWidth-8)/2*1440/25.4))+'"/>' end else if Options.HeaderImagePosition='right' then Layout+='<w:gridCol w:w="'+IntToStr(Round((PageWidth-Options.MarginLeft-Options.MarginRight-Options.HeaderImageWidth-6)*1440/25.4))+'"/><w:gridCol w:w="'+IntToStr(Round((Options.HeaderImageWidth+6)*1440/25.4))+'"/>' else Layout+='<w:gridCol w:w="'+IntToStr(Round((Options.HeaderImageWidth+6)*1440/25.4))+'"/><w:gridCol w:w="'+IntToStr(Round((PageWidth-Options.MarginLeft-Options.MarginRight-Options.HeaderImageWidth-6)*1440/25.4))+'"/>'; Layout+='</w:tblGrid>';
 Header:='<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:tblLayout w:type="fixed"/></w:tblPr>'+Layout+Header+'</w:tbl>';
 SaveText(Base+'word/_rels/tm-header.xml.rels','<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rIdTMLogo" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/tm-header.png"/></Relationships>');
 Nodes:=Types.GetElementsByTagName('Default'); J:=0; try for I:=0 to Nodes.Count-1 do if TDOMElement(Nodes[I]).GetAttribute('Extension')='png' then J:=1 finally Nodes.Free end; if J=0 then begin E:=Types.CreateElement('Default'); Attr(E,'Extension','png'); Attr(E,'ContentType','image/png'); Types.DocumentElement.AppendChild(E) end;
 end;
 if Options.HeaderRule then Header+='<w:p><w:pPr><w:pBdr><w:bottom w:val="single" w:sz="4" w:color="9BA5AF"/></w:pBdr></w:pPr></w:p>';
 Footer:=''; if Options.FooterRule then Footer+='<w:p><w:pPr><w:pBdr><w:top w:val="single" w:sz="4" w:color="9BA5AF"/></w:pBdr></w:pPr></w:p>';
 for I:=0 to 1 do if Options.FooterLines[I]<>'' then Footer+=WordText(Options.FooterLines[I],Options.Styles[dsFooter]);
 Footer+='<w:p><w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText> PAGE </w:instrText></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>';
 Props:=' xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';
 if Header<>'' then begin SaveText(Base+'word/tm-header.xml','<w:hdr'+Props+'>'+Header+'</w:hdr>'); Relationship('rIdTMHeader','header','tm-header.xml'); ContentType('/word/tm-header.xml','application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml'); E:=D.CreateElement('w:headerReference'); Attr(E,'w:type','default'); Attr(E,'r:id','rIdTMHeader'); P.InsertBefore(E,P.FirstChild) end;
 SaveText(Base+'word/tm-footer.xml','<w:ftr'+Props+'>'+Footer+'</w:ftr>'); Relationship('rIdTMFooter','footer','tm-footer.xml'); ContentType('/word/tm-footer.xml','application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml'); E:=D.CreateElement('w:footerReference'); Attr(E,'w:type','default'); Attr(E,'r:id','rIdTMFooter'); Anchor:=P.FirstChild; while (Anchor<>nil) and (UTF8Encode(Anchor.NodeName)='w:headerReference') do Anchor:=Anchor.NextSibling; if Anchor=nil then P.AppendChild(E) else P.InsertBefore(E,Anchor);
 WordStyle('TMBlank','TMBlank',Options.Styles[dsBody]);
 for Name in ImageAlignments do WordStyle('TMImage'+Name,'TMImage'+Name,Options.Styles[dsBody]);
 WordStyle('Normal','Normal',Options.Styles[dsBody]); WordStyle('BodyText','Body Text',Options.Styles[dsBody]); WordStyle('CalculationDescription','Calculation Description',Options.Styles[dsDescription]); WordStyle('CalculationMath','Calculation Math',Options.Styles[dsMath]);
 WordStyle('Title','Title',Options.Styles[dsCoverTitle]); WordStyle('Subtitle','Subtitle',Options.Styles[dsCoverSubtitle]);
 for I:=1 to 3 do WordStyle('Heading'+IntToStr(I),'heading '+IntToStr(I),Options.Styles[TDocumentStyle(Ord(dsHeading1)+I-1)]);
 Anchor:=First(D.DocumentElement,'w:body').FirstChild;
 while Anchor<>nil do begin
 if UTF8Encode(Anchor.NodeName)='w:tbl' then begin
 Part:=First(Anchor,'w:tblGrid'); GridTotal:=0;
 if Part<>nil then begin Nodes:=Part.GetElementsByTagName('w:gridCol');
 try
 for I:=0 to Nodes.Count-1 do GridTotal+=StrToIntDef(UTF8Encode(TDOMElement(Nodes[I]).GetAttribute('w:w')),0);
 if GridTotal>0 then begin GridScale:=(PageWidth-Options.MarginLeft-Options.MarginRight)*1440/25.4/GridTotal;
 for I:=0 to Nodes.Count-1 do Attr(TDOMElement(Nodes[I]),'w:w',IntToStr(Round(StrToIntDef(UTF8Encode(TDOMElement(Nodes[I]).GetAttribute('w:w')),0)*GridScale))) end;
 finally Nodes.Free end; end; end; Anchor:=Anchor.NextSibling;
 end;
 for I:=0 to High(SectionOrder) do begin Anchor:=P.FirstChild; for J:=0 to P.ChildNodes.Count-1 do begin NextAnchor:=Anchor.NextSibling; if UTF8Encode(Anchor.NodeName)=SectionOrder[I] then P.AppendChild(Anchor); Anchor:=NextAnchor end end;
 Nodes:=D.GetElementsByTagName('m:jc'); try for I:=0 to Nodes.Count-1 do Attr(TDOMElement(Nodes[I]),'m:val','left') finally Nodes.Free end;
 Nodes:=Styles.GetElementsByTagName('w:style');
 try for I:=0 to Nodes.Count-1 do begin
 Part:=TDOMElement(Nodes[I]); Name:=UTF8Encode(Part.GetAttribute('w:styleId'));
 if (Name='Normal') or (Name='BodyText') or (Name='TMBlank') or (Name='CalculationDescription') or (Name='CalculationMath') then begin
 E:=Ensure(Styles,Ensure(Styles,Part,'w:pPr'),'w:spacing'); Attr(E,'w:before','0'); Attr(E,'w:after','0');
 if Name='TMBlank' then begin Attr(E,'w:line',IntToStr(Round(Options.Styles[dsBody].Size*20))); Attr(E,'w:lineRule','exact') end;
 if Name='CalculationDescription' then begin Attr(E,'w:before','120'); Attr(E,'w:after','40'); Ensure(Styles,Ensure(Styles,Part,'w:pPr'),'w:keepNext') end;
 if Name='CalculationMath' then Attr(E,'w:after','120');
 end;
 end finally Nodes.Free end;
 WriteXMLFile(D,Base+'word/document.xml'); WriteXMLFile(Styles,Base+'word/styles.xml'); WriteXMLFile(Relations,Base+'word/_rels/document.xml.rels'); WriteXMLFile(Types,Base+'[Content_Types].xml');
 ReadOfficeXML(Settings,Base+'word/settings.xml'); try Attr(Ensure(Settings,Settings.DocumentElement,'w:updateFields'),'w:val','true'); WriteXMLFile(Settings,Base+'word/settings.xml') finally Settings.Free end;
 MetadataFile(Base+'docProps/core.xml','','dc:creator');
 finally D.Free; Styles.Free; Relations.Free; Types.Free end;
 end else begin
 ReadOfficeXML(Styles,Base+'styles.xml');
 try
 FontDecl:=Ensure(Styles,Styles.DocumentElement,'office:font-face-decls');
 for Name in ImageAlignments do ODTFont('TMImage'+Name,'TMImage'+Name,Options.Styles[dsBody]);
 CodeFont:=Options.Styles[dsBody]; CodeFont.Font:='DejaVu Sans Mono'; CodeFont.Size:=9; CodeFont.Color:='#111111';
 ODTFont('TMCode','TMCode',CodeFont);
 ODTFont('Standard','Standard',Options.Styles[dsBody]); ODTFont('Text_20_body','Text body',Options.Styles[dsBody]); ODTFont('Calculation_20_Description','Calculation Description',Options.Styles[dsDescription]); ODTFont('Calculation_20_Math','Calculation Math',Options.Styles[dsMath]);
 ODTFont('Title','Title',Options.Styles[dsCoverTitle]); ODTFont('Subtitle','Subtitle',Options.Styles[dsCoverSubtitle]);
 ODTFont('TMHeaderImage','TMHeaderImage',Options.Styles[dsHeader]); ODTFont('TMBlank','TMBlank',Options.Styles[dsBody]); ODTFont('TMHeader','TMHeader',Options.Styles[dsHeader]); ODTFont('TMFooter','TMFooter',Options.Styles[dsFooter]);
 for I:=1 to 3 do ODTFont('Heading_20_'+IntToStr(I),'Heading '+IntToStr(I),Options.Styles[TDocumentStyle(Ord(dsHeading1)+I-1)]);
 E:=Styles.CreateElement('style:style'); Attr(E,'style:name','TMPageBreak'); Attr(E,'style:family','paragraph'); Part:=Ensure(Styles,E,'style:paragraph-properties'); Attr(Part,'fo:break-before','page'); Attr(Part,'fo:margin-top','0pt'); Attr(Part,'fo:margin-bottom','0pt'); Attr(Part,'fo:line-height','1pt'); Ensure(Styles,Styles.DocumentElement,'office:styles').AppendChild(E);
 Nodes:=Styles.GetElementsByTagName('style:page-layout-properties');
 try for I:=0 to Nodes.Count-1 do begin E:=TDOMElement(Nodes[I]); Attr(E,'fo:page-width',N(PageWidth)+'mm'); Attr(E,'fo:page-height',N(PageHeight)+'mm'); if Landscape then Attr(E,'style:print-orientation','landscape') else Attr(E,'style:print-orientation','portrait'); Attr(E,'fo:margin-top',N(TopMargin)+'mm'); Attr(E,'fo:margin-bottom',N(BottomMargin)+'mm'); Attr(E,'fo:margin-left',N(Options.MarginLeft)+'mm'); Attr(E,'fo:margin-right',N(Options.MarginRight)+'mm') end finally Nodes.Free end;
 Nodes:=Styles.GetElementsByTagName('style:page-layout');
 try for I:=0 to Nodes.Count-1 do begin
 E:=Ensure(Styles,Ensure(Styles,Nodes[I],'style:header-style'),'style:header-footer-properties'); Attr(E,'fo:min-height',N(Max(H,Options.Styles[dsHeader].Size*3*1.3*25.4/72))+'mm'); Attr(E,'fo:margin-bottom','3mm'); Attr(E,'style:dynamic-spacing','false');
 end finally Nodes.Free end;
 Master:=First(Ensure(Styles,Styles.DocumentElement,'office:master-styles'),'style:master-page');
 // Replace the reference template's running matter, rather than duplicating it.
 Anchor:=Master.FirstChild;
 while Anchor<>nil do begin NextAnchor:=Anchor.NextSibling; Name:=UTF8Encode(Anchor.NodeName); if StartsStr('style:header',Name) or StartsStr('style:footer',Name) then begin Master.RemoveChild(Anchor); Anchor.Free end; Anchor:=NextAnchor end;
 Nodes:=Styles.GetElementsByTagName('text:outline-level-style');
 try for I:=0 to Nodes.Count-1 do begin E:=TDOMElement(Nodes[I]); if Options.SummaryNumber then Attr(E,'style:num-format','1') else Attr(E,'style:num-format',''); if I=0 then Attr(E,'text:start-value',IntToStr(Options.SummaryStart)); Attr(E,'text:display-levels',IntToStr(I+1)); Attr(E,'style:num-suffix',' '); end finally Nodes.Free end;
 if Metadata.CoverPage then begin
 E:=Styles.CreateElement('style:master-page'); Attr(E,'style:name','TMFirstPage'); Attr(E,'style:page-layout-name',UTF8Encode(Master.GetAttribute('style:page-layout-name'))); Attr(E,'style:next-style-name',UTF8Encode(Master.GetAttribute('style:name'))); Ensure(Styles,Styles.DocumentElement,'office:master-styles').AppendChild(E);
 E:=Styles.CreateElement('style:style'); Attr(E,'style:name','TMCoverStart'); Attr(E,'style:family','paragraph'); Attr(E,'style:master-page-name','TMFirstPage'); Part:=Ensure(Styles,E,'style:paragraph-properties'); Attr(Part,'fo:margin-top','0pt'); Attr(Part,'fo:margin-bottom','0pt'); Attr(Part,'fo:line-height','1pt'); Ensure(Styles,Styles.DocumentElement,'office:styles').AppendChild(E);
 end;
 Header:=''; for I:=0 to 2 do if Options.HeaderLines[I]<>'' then Header+='<text:p text:style-name="TMHeader">'+X(Options.HeaderLines[I])+'</text:p>';
 if Logo<>'' then begin
 CopyBytes(Logo,Base+'Pictures/tm-header.png');
 Picture:='<draw:frame draw:name="Header logo" text:anchor-type="as-char" svg:width="'+N(W)+'mm" svg:height="'+N(H)+'mm"><draw:image xlink:href="Pictures/tm-header.png" xlink:type="simple" xlink:show="embed" xlink:actuate="onLoad"/></draw:frame>';
 Picture:='<text:p text:style-name="TMHeaderImage">'+Picture+'</text:p>'; if Header='' then Header:='<text:p/>';
 if Options.HeaderImagePosition='right' then Header:='<table:table-cell office:value-type="string">'+Header+'</table:table-cell><table:table-cell office:value-type="string">'+Picture+'</table:table-cell>'
 else if Options.HeaderImagePosition='center' then Header:='<table:table-cell><text:p/></table:table-cell><table:table-cell office:value-type="string">'+Picture+'</table:table-cell><table:table-cell office:value-type="string">'+Header+'</table:table-cell>'
 else Header:='<table:table-cell office:value-type="string">'+Picture+'</table:table-cell><table:table-cell office:value-type="string">'+Header+'</table:table-cell>';
 J:=2; if Options.HeaderImagePosition='center' then J:=3; Header:='<table:table table:name="TMHeaderTable"><table:table-column table:number-columns-repeated="'+IntToStr(J)+'"/><table:table-row>'+Header+'</table:table-row></table:table>';
 ReadOfficeXML(D,Base+'META-INF/manifest.xml'); try E:=D.CreateElement('manifest:file-entry'); Attr(E,'manifest:full-path','Pictures/tm-header.png'); Attr(E,'manifest:media-type','image/png'); D.DocumentElement.AppendChild(E); WriteXMLFile(D,Base+'META-INF/manifest.xml') finally D.Free end;
 end;
 // Parse fragments with the namespace declarations from the document root.
 Props:=''; for J:=0 to Styles.DocumentElement.Attributes.Length-1 do begin E:=TDOMElement(Styles.DocumentElement); Name:=UTF8Encode(E.Attributes[J].NodeName); if StartsStr('xmlns:',Name) then Props+=' '+Name+'="'+X(UTF8Encode(E.Attributes[J].NodeValue))+'"' end;
 if Header<>'' then begin SaveText(Base+'header-fragment.xml','<style:header'+Props+'>'+Header+'</style:header>'); ReadOfficeXML(D,Base+'header-fragment.xml'); try Master.AppendChild(Styles.ImportNode(D.DocumentElement,True)) finally D.Free end; DeleteFile(Base+'header-fragment.xml') end;
 Footer:=''; for I:=0 to 1 do if Options.FooterLines[I]<>'' then Footer+='<text:p text:style-name="TMFooter">'+X(Options.FooterLines[I])+'</text:p>';
 Footer+='<text:p text:style-name="TMFooter"><text:page-number text:select-page="current">1</text:page-number></text:p>';
 SaveText(Base+'footer-fragment.xml','<style:footer'+Props+'>'+Footer+'</style:footer>'); ReadOfficeXML(D,Base+'footer-fragment.xml'); try Master.AppendChild(Styles.ImportNode(D.DocumentElement,True)) finally D.Free end; DeleteFile(Base+'footer-fragment.xml');
 Nodes:=Styles.GetElementsByTagName('style:style'); try for I:=0 to Nodes.Count-1 do if TDOMElement(Nodes[I]).GetAttribute('style:name')='TMHeaderImage' then begin E:=Ensure(Styles,Nodes[I],'style:paragraph-properties'); Attr(E,'fo:text-align',Options.HeaderImagePosition) end else if TDOMElement(Nodes[I]).GetAttribute('style:name')='TMBlank' then begin E:=Ensure(Styles,Nodes[I],'style:paragraph-properties'); Attr(E,'fo:margin-top','0pt'); Attr(E,'fo:margin-bottom','0pt'); Attr(E,'fo:line-height',N(Options.Styles[dsBody].Size)+'pt') end finally Nodes.Free end;
 WriteXMLFile(Styles,Base+'styles.xml'); MetadataFile(Base+'meta.xml','office:meta','meta:initial-creator');
 finally Styles.Free end;
 end;
 ZipFolder(Base,Archive,LowerCase(ExtractFileExt(Archive))='.odt');
end;
end.
