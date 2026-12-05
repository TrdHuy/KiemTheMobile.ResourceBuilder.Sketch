using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEngine;

// Chạy trong project Unity dùng để đóng gói, với -spritePackage và -bundleOut.
public static class BuildCharacterBundles
{
    [Serializable] class Cell { public string name, sheet; public int[] source_rect, atlas_rect; }
    [Serializable] class Bundle { public string path, address; public int width, height; public Cell[] sprites; }
    [Serializable] class Settings { public int ppu; public float[] pivot_normalized; }
    [Serializable] class Manifest { public Bundle[] bundles; public Settings import_settings; }
    class Sheet { public Color32[] pixels; public int width, height; }

    static string Argument(string key)
    {
        string[] args = Environment.GetCommandLineArgs();
        int i = Array.IndexOf(args, key);
        if (i < 0 || i + 1 == args.Length) throw new ArgumentException(key);
        return Path.GetFullPath(args[i + 1]);
    }

    static Sheet ReadSheet(string path)
    {
        var tex = new Texture2D(2, 2, TextureFormat.RGBA32, false);
        if (!tex.LoadImage(File.ReadAllBytes(path))) throw new InvalidDataException(path);
        var sheet = new Sheet { pixels = tex.GetPixels32(), width = tex.width, height = tex.height };
        UnityEngine.Object.DestroyImmediate(tex);
        return sheet;
    }

    static Rect RectOf(int[] v) { return new Rect(v[0], v[1], v[2], v[3]); }

    static string MakeAtlas(string folder, string package, Bundle b, Settings settings, Dictionary<string, Sheet> sheets)
    {
        var atlas = new Color32[b.width * b.height];
        var slices = new List<SpriteMetaData>();
        foreach (var sprite in b.sprites)
        {
            Sheet sheet;
            if (!sheets.TryGetValue(sprite.sheet, out sheet))
                sheets[sprite.sheet] = sheet = ReadSheet(Path.Combine(package, sprite.sheet));
            var src = sprite.source_rect;
            var dst = sprite.atlas_rect;
            int bottom = sheet.height - src[1] - src[3];
            for (int row = 0; row < src[3]; row++)
                Array.Copy(sheet.pixels, (bottom + row) * sheet.width + src[0], atlas,
                           (dst[1] + row) * b.width + dst[0], src[2]);
            slices.Add(new SpriteMetaData { name = sprite.name, rect = RectOf(dst),
                alignment = (int)SpriteAlignment.Custom, pivot = new Vector2(settings.pivot_normalized[0], settings.pivot_normalized[1]) });
        }
        string path = folder + "/" + Path.ChangeExtension(b.path, ".png");
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        var tex = new Texture2D(b.width, b.height, TextureFormat.RGBA32, false);
        tex.SetPixels32(atlas);
        tex.Apply();
        File.WriteAllBytes(path, tex.EncodeToPNG());
        UnityEngine.Object.DestroyImmediate(tex);
        AssetDatabase.ImportAsset(path, ImportAssetOptions.ForceSynchronousImport);
        var imp = (TextureImporter)AssetImporter.GetAtPath(path);
        imp.textureType = TextureImporterType.Sprite;
        imp.spriteImportMode = SpriteImportMode.Multiple;
        imp.maxTextureSize = Mathf.NextPowerOfTwo(Math.Max(b.width, b.height));
        imp.spritePixelsPerUnit = settings.ppu;
        imp.mipmapEnabled = false;
        imp.filterMode = FilterMode.Point;
        imp.npotScale = TextureImporterNPOTScale.None;
        imp.alphaIsTransparency = false;
        imp.textureCompression = TextureImporterCompression.Uncompressed;
        var options = new TextureImporterSettings();
        imp.ReadTextureSettings(options);
        options.spriteMeshType = SpriteMeshType.FullRect;
        imp.SetTextureSettings(options);
        // Một số nền tảng mặc định chọn định dạng nén riêng.
        var platform = imp.GetPlatformTextureSettings(BuildPipeline.GetBuildTargetGroup(EditorUserBuildSettings.activeBuildTarget).ToString());
        platform.overridden = true;
        platform.format = TextureImporterFormat.RGBA32;
        platform.maxTextureSize = imp.maxTextureSize;
        imp.SetPlatformTextureSettings(platform);
        imp.spritesheet = slices.ToArray();
        imp.SaveAndReimport();
        return path;
    }

    static void Verify(string path, Bundle b, Settings settings)
    {
        var bundle = AssetBundle.LoadFromFile(path);
        if (bundle == null) throw new InvalidDataException(path);
        try
        {
            var sprites = bundle.LoadAssetWithSubAssets<Sprite>(b.address).ToDictionary(s => s.name);
            if (sprites.Count != b.sprites.Length) throw new InvalidDataException("Số sprite sai: " + path);
            foreach (var cell in b.sprites)
            {
                Sprite s = sprites[cell.name];
                var rect = RectOf(cell.atlas_rect);
                var pivot = Vector2.Scale(rect.size, new Vector2(settings.pivot_normalized[0], settings.pivot_normalized[1]));
                if (s.rect != rect || s.pivot != pivot || s.pixelsPerUnit != settings.ppu ||
                    s.texture.width != b.width || s.texture.height != b.height || s.texture.filterMode != FilterMode.Point ||
                    s.texture.mipmapCount != 1 || s.texture.format != TextureFormat.RGBA32)
                    throw new InvalidDataException("Thông số import sai: " + path + "/" + s.name);
            }
        }
        finally { bundle.Unload(true); }
    }

    public static void Build()
    {
        try
        {
            string package = Argument("-spritePackage"), output = Argument("-bundleOut");
            var m = JsonUtility.FromJson<Manifest>(File.ReadAllText(Path.Combine(package, "manifest.json")));
            var sheets = new Dictionary<string, Sheet>();
            var builds = new List<AssetBundleBuild>();
            string stage = Path.GetFullPath("Library/CharacterSpriteBundleBuild");
            Directory.CreateDirectory(stage);
            foreach (var b in m.bundles)
            {
                string atlas = MakeAtlas("Assets/CharacterSpriteBuild", package, b, m.import_settings, sheets);
                string internalName = b.path.ToLowerInvariant();
                Directory.CreateDirectory(Path.Combine(stage, Path.GetDirectoryName(internalName)));
                builds.Add(new AssetBundleBuild { assetBundleName = internalName, assetNames = new[] {atlas}, addressableNames = new[] {b.address} });
            }
            var target = EditorUserBuildSettings.activeBuildTarget;
            var options = BuildAssetBundleOptions.ChunkBasedCompression | BuildAssetBundleOptions.StrictMode;
            if (BuildPipeline.BuildAssetBundles(stage, builds.ToArray(), options, target) == null)
                throw new InvalidOperationException("Unity build bundle thất bại");
            foreach (var b in m.bundles)
            {
                string final = Path.Combine(output, b.path);
                Directory.CreateDirectory(Path.GetDirectoryName(final));
                File.Copy(Path.Combine(stage, b.path.ToLowerInvariant()), final, true);
                Verify(final, b, m.import_settings);
            }
            Debug.Log("SPRITE_BUNDLES_VERIFIED target=" + target + " bundles=" + m.bundles.Length + " sprites=" + m.bundles.Sum(b => b.sprites.Length));
            EditorApplication.Exit(0);
        }
        catch (Exception e) { Debug.LogException(e); EditorApplication.Exit(1); }
    }
}
