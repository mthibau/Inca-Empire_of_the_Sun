using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Inca.Data;
using UnityEditor;
using UnityEngine;

public static class IncaDataImporter
{
    static string Root;   // pasta que contém Data e Art
    static string Out => Root + "/Data/Generated";

    static bool FindRoot()
    {
        foreach (var guid in AssetDatabase.FindAssets("resources t:TextAsset"))
        {
            var path = AssetDatabase.GUIDToAssetPath(guid);
            if (!path.EndsWith("/Data/resources.csv")) continue;
            var root = path.Substring(0, path.Length - "/Data/resources.csv".Length);
            if (!File.Exists(root + "/Data/fauna.csv") || !File.Exists(root + "/Data/recipes.csv")) continue;
            Root = root;
            return true;
        }
        return false;
    }

    [MenuItem("INCA/Data Import")]
    public static void Import()
    {
        if (!FindRoot())
        {
            Debug.LogError("INCA: não encontrei uma pasta Data com resources.csv, fauna.csv e recipes.csv. " +
                           "Copie a pasta Assets/INCA/Data do zip para o projeto.");
            return;
        }

        var db = Load<GameDatabase>("", "GameDatabase");
        db.resources.Clear(); db.fauna.Clear(); db.recipes.Clear(); db.ClearCache();

        var res = new Dictionary<string, ResourceDefinition>();
        foreach (var c in Rows("resources.csv"))
        {
            var r = Load<ResourceDefinition>("Resources_", c[0]);
            r.id = c[0]; r.displayName = c[1];
            r.category = Parse<ResourceCategory>(c[2]);
            r.tier = Parse<ResourceTier>(c[3]);
            r.storage = Parse<StorageType>(c[4]);
            r.biomes = Split(c[5], '|').Select(Parse<Biome>).ToList();
            r.status = c[6];
            r.icon = Icon(c[7]);
            EditorUtility.SetDirty(r);
            res.Add(r.id, r); db.resources.Add(r);
        }

        foreach (var c in Rows("fauna.csv"))
        {
            var f = Load<FaunaDefinition>("Fauna", c[0]);
            f.id = c[0]; f.displayName = c[1];
            f.hasBiome = c[2] != "";
            if (f.hasBiome) f.biome = Parse<Biome>(c[2]);
            f.outputs = Split(c[3], '|').Select(id => res[id]).ToList();
            f.canTransport = c[4] == "1";
            f.icon = Icon(c[5]);
            EditorUtility.SetDirty(f);
            db.fauna.Add(f);
        }

        foreach (var c in Rows("recipes.csv"))
        {
            var x = Load<RecipeDefinition>("Recipes", "R_" + c[0]);
            x.output = res[c[0]]; x.workshop = c[1];
            x.inputs = Split(c[2], ',').Select(part =>
            {
                var kv = part.Split(':');
                return new Ingredient
                {
                    options = Split(kv[0], '|').Select(id => res[id]).ToList(),
                    amount = int.Parse(kv[1])
                };
            }).ToList();
            x.outputAmount = int.Parse(c[3]);
            x.requiresWater = c[4] == "1";
            EditorUtility.SetDirty(x);
            db.recipes.Add(x);
        }

        EditorUtility.SetDirty(db);
        AssetDatabase.SaveAssets();
        Debug.Log($"INCA: {db.resources.Count} recursos, {db.fauna.Count} animais, {db.recipes.Count} receitas.");
    }

    static IEnumerable<string[]> Rows(string file) =>
        File.ReadAllLines($"{Root}/Data/{file}").Skip(1)
            .Where(l => l.Trim().Length > 0).Select(l => l.Split(';'));

    static string[] Split(string s, char sep) => s.Split(new[] { sep }, StringSplitOptions.RemoveEmptyEntries);

    static T Parse<T>(string s) where T : struct => (T)Enum.Parse(typeof(T), s);

    // Reaproveita o asset existente para não quebrar referências.
    static T Load<T>(string folder, string name) where T : ScriptableObject
    {
        var dir = folder == "" ? Out : $"{Out}/{folder.TrimEnd('_')}";
        Directory.CreateDirectory(dir);
        AssetDatabase.Refresh();
        var path = $"{dir}/{name}.asset";
        var asset = AssetDatabase.LoadAssetAtPath<T>(path);
        if (asset == null)
        {
            asset = ScriptableObject.CreateInstance<T>();
            AssetDatabase.CreateAsset(asset, path);
        }
        return asset;
    }

    static Sprite Icon(string code)
    {
        if (code == "") return null;
        var path = $"{Root}/Art/Icons/{code}.png";
        var importer = AssetImporter.GetAtPath(path) as TextureImporter;
        if (importer == null) { Debug.LogWarning("Ícone ausente: " + path); return null; }
        if (importer.textureType != TextureImporterType.Sprite || importer.spriteImportMode != SpriteImportMode.Single)
        {
            importer.textureType = TextureImporterType.Sprite;
            importer.spriteImportMode = SpriteImportMode.Single;
            importer.SaveAndReimport();
        }
        return AssetDatabase.LoadAssetAtPath<Sprite>(path);
    }
}