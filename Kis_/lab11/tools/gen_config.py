"""Генерирует XML-описание объектов конфигурации для ЛР 11 (формат выгрузки 1С 8.5, version 2.21).

Создаёт в каталоге config/:
  ExternalDataSources/ExternalSQL.xml           — внешний источник данных
  ExternalDataSources/ExternalSQL/Tables/*.xml  — таблицы Контрагенты, Товары
  Reports/ТоварыИзВнешнейБД.xml (+ шаблон СКД)  — отчёт на СКД

UUID фиксированы (uuid5 от имени), чтобы повторный запуск давал те же файлы.
"""
import os
import sys
import uuid

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "config")
NS = uuid.UUID("6f1c2a52-4b0e-4a8e-9a43-11a0b5c0de11")

HEADER = (
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<MetaDataObject xmlns="http://v8.1c.ru/8.3/MDClasses" xmlns:app="http://v8.1c.ru/8.2/managed-application/core" '
    'xmlns:cfg="http://v8.1c.ru/8.1/data/enterprise/current-config" xmlns:cmi="http://v8.1c.ru/8.2/managed-application/cmi" '
    'xmlns:ent="http://v8.1c.ru/8.1/data/enterprise" xmlns:lf="http://v8.1c.ru/8.2/managed-application/logform" '
    'xmlns:style="http://v8.1c.ru/8.1/data/ui/style" xmlns:sys="http://v8.1c.ru/8.1/data/ui/fonts/system" '
    'xmlns:v8="http://v8.1c.ru/8.1/data/core" xmlns:v8ui="http://v8.1c.ru/8.1/data/ui" '
    'xmlns:web="http://v8.1c.ru/8.1/data/ui/colors/web" xmlns:win="http://v8.1c.ru/8.1/data/ui/colors/windows" '
    'xmlns:xen="http://v8.1c.ru/8.3/xcf/enums" xmlns:xpr="http://v8.1c.ru/8.3/xcf/predef" '
    'xmlns:xr="http://v8.1c.ru/8.3/xcf/readable" xmlns:xs="http://www.w3.org/2001/XMLSchema" '
    'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" version="2.21">\n'
)
FOOTER = "</MetaDataObject>\n"


def uid(*parts):
    return str(uuid.uuid5(NS, "/".join(parts)))


def synonym(text):
    return (f"<Synonym><v8:item><v8:lang>ru</v8:lang><v8:content>{text}</v8:content>"
            f"</v8:item></Synonym>")


def gen_type(name, category, key):
    return (f'\t\t\t<xr:GeneratedType name="{name}" category="{category}">\n'
            f'\t\t\t\t<xr:TypeId>{uid(key, category, "type")}</xr:TypeId>\n'
            f'\t\t\t\t<xr:ValueId>{uid(key, category, "value")}</xr:ValueId>\n'
            f'\t\t\t</xr:GeneratedType>\n')


def write(rel, text):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8-sig") as f:
        f.write(text)


SOURCE = "ExternalSQL"

# Таблица -> (синоним, [(поле, тип, длина/точность, синоним)])
TABLES = {
    "Контрагенты": ("Контрагенты (внешняя БД)", [
        ("Код", "string", 10, "Код"),
        ("Наименование", "string", 100, "Наименование"),
        ("ИНН", "string", 12, "ИНН"),
        ("КПП", "string", 9, "КПП"),
        ("ЮрАдрес", "string", 200, "Юридический адрес"),
    ]),
    "Товары": ("Товары (внешняя БД)", [
        ("Код", "string", 10, "Код"),
        ("Наименование", "string", 100, "Наименование"),
        ("Цена", "number", (10, 2), "Цена"),
    ]),
}


def type_xml(kind, size):
    if kind == "string":
        return ("<Type><v8:Type>xs:string</v8:Type><v8:StringQualifiers>"
                f"<v8:Length>{size}</v8:Length><v8:AllowedLength>Variable</v8:AllowedLength>"
                "</v8:StringQualifiers></Type>")
    digits, frac = size
    return ("<Type><v8:Type>xs:decimal</v8:Type><v8:NumberQualifiers>"
            f"<v8:Digits>{digits}</v8:Digits><v8:FractionDigits>{frac}</v8:FractionDigits>"
            "<v8:AllowedSign>Any</v8:AllowedSign></v8:NumberQualifiers></Type>")


def fill_value(kind):
    return '<FillValue xsi:type="xs:string"/>' if kind == "string" else '<FillValue xsi:type="xs:decimal">0</FillValue>'


def field_xml(table, name, kind, size, syn):
    key = name == "Код"
    return f"""\t\t\t<Field uuid="{uid(SOURCE, table, name)}">
\t\t\t\t<Properties>
\t\t\t\t\t<Name>{name}</Name>
\t\t\t\t\t{synonym(syn)}
\t\t\t\t\t<Comment/>
\t\t\t\t\t{type_xml(kind, size)}
\t\t\t\t\t<PasswordMode>false</PasswordMode>
\t\t\t\t\t<Format/>
\t\t\t\t\t<EditFormat/>
\t\t\t\t\t<ToolTip/>
\t\t\t\t\t<MarkNegatives>false</MarkNegatives>
\t\t\t\t\t<Mask/>
\t\t\t\t\t<MultiLine>false</MultiLine>
\t\t\t\t\t<ExtendedEdit>false</ExtendedEdit>
\t\t\t\t\t<MinValue xsi:nil="true"/>
\t\t\t\t\t<MaxValue xsi:nil="true"/>
\t\t\t\t\t<FillFromFillingValue>false</FillFromFillingValue>
\t\t\t\t\t{fill_value(kind)}
\t\t\t\t\t<FillChecking>DontCheck</FillChecking>
\t\t\t\t\t<ChoiceParameterLinks/>
\t\t\t\t\t<ChoiceParameters/>
\t\t\t\t\t<QuickChoice>Auto</QuickChoice>
\t\t\t\t\t<CreateOnInput>Auto</CreateOnInput>
\t\t\t\t\t<ChoiceHistoryOnInput>Auto</ChoiceHistoryOnInput>
\t\t\t\t\t<ChoiceForm/>
\t\t\t\t\t<NameInDataSource>{name}</NameInDataSource>
\t\t\t\t\t<ReadOnly>false</ReadOnly>
\t\t\t\t\t<AllowNull>{"false" if key else "true"}</AllowNull>
\t\t\t\t</Properties>
\t\t\t</Field>
"""


def table_xml(table, syn, fields):
    full = f"{SOURCE}.{table}"
    key_field = f"ExternalDataSource.{SOURCE}.Table.{table}.Field.Код"
    types = "".join(gen_type(f"ExternalDataSourceTable{c}.{full}", c, full) for c in (
        "Manager", "Object", "Ref", "List", "Record", "RecordSet", "RecordKey", "RecordManager"))
    return HEADER + f"""\t<Table uuid="{uid(SOURCE, table)}">
\t\t<InternalInfo>
{types}\t\t</InternalInfo>
\t\t<Properties>
\t\t\t<Name>{table}</Name>
\t\t\t{synonym(syn)}
\t\t\t<Comment/>
\t\t\t<TableType>Table</TableType>
\t\t\t<NameInDataSource>{table}</NameInDataSource>
\t\t\t<ExpressionInDataSource/>
\t\t\t<TableDataType>ObjectData</TableDataType>
\t\t\t<KeyFields>
\t\t\t\t<xr:Field>{key_field}</xr:Field>
\t\t\t</KeyFields>
\t\t\t<PresentationField>ExternalDataSource.{SOURCE}.Table.{table}.Field.Наименование</PresentationField>
\t\t\t<ParentField/>
\t\t\t<UnfilledParentValue xsi:nil="true"/>
\t\t\t<Characteristics/>
\t\t\t<UseStandardCommands>true</UseStandardCommands>
\t\t\t<QuickChoice>false</QuickChoice>
\t\t\t<InputByString>
\t\t\t\t<xr:Field>{key_field}</xr:Field>
\t\t\t</InputByString>
\t\t\t<CreateOnInput>Auto</CreateOnInput>
\t\t\t<SearchStringModeOnInputByString>Begin</SearchStringModeOnInputByString>
\t\t\t<ChoiceDataGetModeOnInputByString>Directly</ChoiceDataGetModeOnInputByString>
\t\t\t<ChoiceHistoryOnInput>Auto</ChoiceHistoryOnInput>
\t\t\t<DefaultObjectForm/>
\t\t\t<DefaultRecordForm/>
\t\t\t<DefaultListForm/>
\t\t\t<DefaultChoiceForm/>
\t\t\t<ObjectPresentation/>
\t\t\t<ExtendedObjectPresentation/>
\t\t\t<RecordPresentation/>
\t\t\t<ExtendedRecordPresentation/>
\t\t\t<ListPresentation/>
\t\t\t<ExtendedListPresentation/>
\t\t\t<Explanation/>
\t\t\t<IncludeHelpInContents>false</IncludeHelpInContents>
\t\t\t<ReadOnly>false</ReadOnly>
\t\t\t<TransactionsIsolationLevel>Auto</TransactionsIsolationLevel>
\t\t\t<DataVersionField/>
\t\t\t<EditType>InDialog</EditType>
\t\t\t<BasedOn/>
\t\t\t<DataLockFields/>
\t\t\t<DataLockControlMode>Managed</DataLockControlMode>
\t\t</Properties>
\t\t<ChildObjects>
{"".join(field_xml(table, *f) for f in fields)}\t\t</ChildObjects>
\t</Table>
""" + FOOTER


def source_xml():
    types = "".join(gen_type(f"ExternalDataSource{c}.{SOURCE}", c, SOURCE)
                    for c in ("Manager", "TablesManager", "CubesManager"))
    children = "".join(f"\t\t\t<Table>{t}</Table>\n" for t in TABLES)
    return HEADER + f"""\t<ExternalDataSource uuid="{uid(SOURCE)}">
\t\t<InternalInfo>
{types}\t\t</InternalInfo>
\t\t<Properties>
\t\t\t<Name>{SOURCE}</Name>
\t\t\t{synonym("Внешняя БД (ODBC)")}
\t\t\t<Comment>DSN=ExternalDB_Lab</Comment>
\t\t\t<DataLockControlMode>Managed</DataLockControlMode>
\t\t</Properties>
\t\t<ChildObjects>
{children}\t\t</ChildObjects>
\t</ExternalDataSource>
""" + FOOTER


REPORT = "ТоварыИзВнешнейБД"


def report_xml():
    types = (gen_type(f"ReportObject.{REPORT}", "Object", REPORT)
             + gen_type(f"ReportManager.{REPORT}", "Manager", REPORT))
    return HEADER + f"""\t<Report uuid="{uid("Report", REPORT)}">
\t\t<InternalInfo>
{types}\t\t</InternalInfo>
\t\t<Properties>
\t\t\t<Name>{REPORT}</Name>
\t\t\t{synonym("Товары из внешней БД")}
\t\t\t<Comment/>
\t\t\t<UseStandardCommands>true</UseStandardCommands>
\t\t\t<DefaultForm/>
\t\t\t<AuxiliaryForm/>
\t\t\t<MainDataCompositionSchema>Report.{REPORT}.Template.ОсновнаяСхемаКомпоновкиДанных</MainDataCompositionSchema>
\t\t\t<DefaultSettingsForm/>
\t\t\t<AuxiliarySettingsForm/>
\t\t\t<DefaultVariantForm/>
\t\t\t<AuxiliaryVariantForm/>
\t\t\t<VariantsStorage/>
\t\t\t<SettingsStorage/>
\t\t\t<IncludeHelpInContents>false</IncludeHelpInContents>
\t\t\t<ExtendedPresentation/>
\t\t\t<Explanation/>
\t\t</Properties>
\t\t<ChildObjects>
\t\t\t<Template>ОсновнаяСхемаКомпоновкиДанных</Template>
\t\t</ChildObjects>
\t</Report>
""" + FOOTER


def template_xml():
    return HEADER + f"""\t<Template uuid="{uid("Report", REPORT, "dcs")}">
\t\t<Properties>
\t\t\t<Name>ОсновнаяСхемаКомпоновкиДанных</Name>
\t\t\t{synonym("Основная схема компоновки данных")}
\t\t\t<Comment/>
\t\t\t<TemplateType>DataCompositionSchema</TemplateType>
\t\t</Properties>
\t</Template>
""" + FOOTER


def dcs_field(path, title):
    return f"""\t\t<field xsi:type="DataSetFieldField">
\t\t\t<dataPath>{path}</dataPath>
\t\t\t<field>{path}</field>
\t\t\t<title xsi:type="v8:LocalStringType"><v8:item><v8:lang>ru</v8:lang><v8:content>{title}</v8:content></v8:item></title>
\t\t</field>
"""


def dcs_xml():
    fields = [("Код", "Код"), ("Наименование", "Наименование"), ("Цена", "Цена")]
    selection = "".join(
        f"\t\t\t\t<dcsset:item xsi:type=\"dcsset:SelectedItemField\"><dcsset:field>{p}</dcsset:field></dcsset:item>\n"
        for p, _ in fields)
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<DataCompositionSchema xmlns="http://v8.1c.ru/8.1/data-composition-system/schema" xmlns:dcscom="http://v8.1c.ru/8.1/data-composition-system/common" xmlns:dcscor="http://v8.1c.ru/8.1/data-composition-system/core" xmlns:dcsset="http://v8.1c.ru/8.1/data-composition-system/settings" xmlns:v8="http://v8.1c.ru/8.1/data/core" xmlns:v8ui="http://v8.1c.ru/8.1/data/ui" xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
\t<dataSource>
\t\t<name>ИсточникДанных1</name>
\t\t<dataSourceType>Local</dataSourceType>
\t</dataSource>
\t<dataSet xsi:type="DataSetQuery">
\t\t<name>Товары</name>
{"".join(dcs_field(p, t) for p, t in fields)}\t\t<dataSource>ИсточникДанных1</dataSource>
\t\t<query>ВЫБРАТЬ
\tТовары.Код КАК Код,
\tТовары.Наименование КАК Наименование,
\tТовары.Цена КАК Цена
ИЗ
\tВнешнийИсточникДанных.{SOURCE}.Таблица.Товары КАК Товары
ГДЕ
\tТовары.Цена &gt; &amp;ЦенаБольше

УПОРЯДОЧИТЬ ПО
\tЦена УБЫВ</query>
\t</dataSet>
\t<parameter>
\t\t<name>ЦенаБольше</name>
\t\t<title xsi:type="v8:LocalStringType"><v8:item><v8:lang>ru</v8:lang><v8:content>Цена больше</v8:content></v8:item></title>
\t\t<valueType>
\t\t\t<v8:Type>xs:decimal</v8:Type>
\t\t\t<v8:NumberQualifiers><v8:Digits>10</v8:Digits><v8:FractionDigits>2</v8:FractionDigits><v8:AllowedSign>Any</v8:AllowedSign></v8:NumberQualifiers>
\t\t</valueType>
\t\t<value xsi:type="xs:decimal">0</value>
\t\t<useRestriction>false</useRestriction>
\t</parameter>
\t<settingsVariant>
\t\t<dcsset:name>Основной</dcsset:name>
\t\t<dcsset:presentation xsi:type="v8:LocalStringType"><v8:item><v8:lang>ru</v8:lang><v8:content>Товары из внешней БД</v8:content></v8:item></dcsset:presentation>
\t\t<dcsset:settings>
\t\t\t<dcsset:selection>
{selection}\t\t\t</dcsset:selection>
\t\t\t<dcsset:dataParameters>
\t\t\t\t<dcscor:item xsi:type="dcsset:SettingsParameterValue">
\t\t\t\t\t<dcscor:parameter>ЦенаБольше</dcscor:parameter>
\t\t\t\t\t<dcscor:value xsi:type="xs:decimal">0</dcscor:value>
\t\t\t\t\t<dcsset:userSettingID>{uid("Report", REPORT, "ЦенаБольше")}</dcsset:userSettingID>
\t\t\t\t</dcscor:item>
\t\t\t</dcsset:dataParameters>
\t\t\t<dcsset:item xsi:type="dcsset:StructureItemGroup">
\t\t\t\t<dcsset:order><dcsset:item xsi:type="dcsset:OrderItemAuto"/></dcsset:order>
\t\t\t\t<dcsset:selection><dcsset:item xsi:type="dcsset:SelectedItemAuto"/></dcsset:selection>
\t\t\t</dcsset:item>
\t\t</dcsset:settings>
\t</settingsVariant>
</DataCompositionSchema>
"""


def main():
    write(f"ExternalDataSources/{SOURCE}.xml", source_xml())
    for table, (syn, fields) in TABLES.items():
        write(f"ExternalDataSources/{SOURCE}/Tables/{table}.xml", table_xml(table, syn, fields))
    write(f"Reports/{REPORT}.xml", report_xml())
    write(f"Reports/{REPORT}/Templates/ОсновнаяСхемаКомпоновкиДанных.xml", template_xml())
    write(f"Reports/{REPORT}/Templates/ОсновнаяСхемаКомпоновкиДанных/Ext/Template.xml", dcs_xml())
    print("written to", os.path.normpath(ROOT), file=sys.stderr)


if __name__ == "__main__":
    main()
