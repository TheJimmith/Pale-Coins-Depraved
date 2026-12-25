using System.Linq;
using System.IO;
UndertaleModLib.Compiler.CodeImportGroup group = new(Data) { AutoCreateAssets = false };
foreach (var file in Directory.GetFiles("edits","*.gml").OrderBy(x => x, System.StringComparer.Ordinal))
    group.QueueReplace(Path.GetFileNameWithoutExtension(file),File.ReadAllText(file));
group.Import();

