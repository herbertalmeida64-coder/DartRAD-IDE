# TDataSource

Links a dataset to the controls.

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `DataSource1` is called `dataSource1`.

Keywords: TDataSource, DataSource.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| DataSet | `dataSet` | TDataSet | null | The dataset (TMemTable, TSupabaseTable…) the records come from. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

