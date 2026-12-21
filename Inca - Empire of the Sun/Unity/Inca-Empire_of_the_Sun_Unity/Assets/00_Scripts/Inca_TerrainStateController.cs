using System;
using System.Collections.Generic;
using UnityEngine;

// The source TerrainData assets are read-only during play.
// A terrain tile gets its own temporary copy only when first prepared.
[DefaultExecutionOrder(-500)]
[DisallowMultipleComponent]
public sealed class Inca_TerrainStateController : MonoBehaviour
{
    [Serializable]
    public sealed class Tile
    {
        public Terrain terrain;
        public TerrainData natural;
        public TerrainData prepared;
        [NonSerialized] public TerrainData runtime;
        [NonSerialized] public TerrainData original;
    }

    public Tile[] tiles = new Tile[0];
    public static Inca_TerrainStateController Instance { get; private set; }
    public bool Ready { get; private set; }
    public event Action TerrainUpdated;
    private readonly HashSet<Inca_District> active = new HashSet<Inca_District>();

    private void Awake()
    {
        if (Instance != null && Instance != this)
        {
            Debug.LogError("INCA: duplicate Terrain State Controller.", this);
            enabled = false;
            return;
        }
        Instance = this;
        Ready = ValidateConfiguration(out string error);
        if (!Ready) { Debug.LogError("INCA: " + error, this); return; }
        foreach (Tile t in tiles)
        {
            t.original = t.terrain.terrainData;
            Assign(t, t.natural);
        }

        // Start with authored flags, never with the Editor's global preview state.
        foreach (Inca_District d in FindObjectsByType<Inca_District>(FindObjectsSortMode.None))
        {
            if (!d.prepared || d.districtType == Inca_DistrictType.Nature) continue;
            if (!TrySetDistrictPrepared(d, true, out error))
            {
                d.prepared = false;
                Debug.LogError("INCA: initial district " + d.districtID + ": " + error, d);
            }
        }
    }

    public bool ValidateConfiguration(out string error)
    {
        error = "";
        if (tiles == null || tiles.Length != 4) { error = "Configure the four Cusco tiles in Sculptor V3."; return false; }
        var seen = new HashSet<Terrain>();
        var sources = new HashSet<TerrainData>();
        foreach (Tile t in tiles)
        {
            if (t == null || !t.terrain || !t.natural || !t.prepared || !seen.Add(t.terrain))
            { error = "Missing or duplicate tile/state reference."; return false; }
            if (!sources.Add(t.natural) || !sources.Add(t.prepared))
            { error = "TerrainData assets must be unique for each tile and state."; return false; }
            if (t.natural.heightmapResolution != t.prepared.heightmapResolution ||
                t.natural.size != t.prepared.size || t.natural.size.x <= 0 ||
                t.natural.size.z <= 0 || t.natural.size.y <= 0)
            { error = "Natural/Prepared resolution or terrain size mismatch: " + t.terrain.name; return false; }
            if (!t.terrain.GetComponent<TerrainCollider>())
            { error = "TerrainCollider missing: " + t.terrain.name; return false; }
        }
        return true;
    }

    private static void Assign(Tile t, TerrainData data)
    {
        t.terrain.terrainData = data;
        var collider = t.terrain.GetComponent<TerrainCollider>();
        if (collider) collider.terrainData = data;
        t.terrain.Flush();
    }

    public bool TrySetDistrictPrepared(Inca_District district, bool ready, out string error)
    {
        error = "";
        if (!Ready) { error = "Terrain State Controller is not configured."; return false; }
        if (!district || district.districtType == Inca_DistrictType.Nature ||
            district.vertices == null || district.vertices.Count < 3)
        { error = "Select a valid developable district."; return false; }

        if (active.Contains(district) == ready)
        {
            district.prepared = ready;
            return true;
        }

        Rect bounds = Inca_TerrainRegion.Bounds(district.vertices);
        var affected = new List<Tile>();
        foreach (Tile t in tiles)
            if (Inca_TerrainRegion.Intersects(t.terrain, bounds)) affected.Add(t);
        if (affected.Count == 0) { error = "District is outside the configured terrain."; return false; }

        // Read only the affected rects. All overlapping active masks are preserved,
        // including coincident samples on neighboring district boundaries.
        var remaining = new List<Inca_District>();
        foreach (Inca_District d in active)
            if (d && d != district &&
                Inca_TerrainRegion.Touches(Inca_TerrainRegion.Bounds(d.vertices), bounds))
                remaining.Add(d);

        foreach (Tile t in affected)
        {
            RectInt r = Inca_TerrainRegion.SampleRect(t.terrain, bounds);
            if (r.width <= 0 || r.height <= 0) continue;
            float[,] natural = t.natural.GetHeights(r.x, r.y, r.width, r.height);
            float[,] prepared = t.prepared.GetHeights(r.x, r.y, r.width, r.height);
            float[,] current = (t.runtime ? t.runtime : t.natural).GetHeights(r.x, r.y, r.width, r.height);
            bool changed = false;
            for (int z = 0; z < r.height; z++)
            for (int x = 0; x < r.width; x++)
            {
                if (natural[z,x] == prepared[z,x]) continue;
                Vector2 p = Inca_TerrainRegion.WorldSample(t.terrain, r.x+x, r.y+z);
                if (!district.Contains(p)) continue;
                bool usePrepared = ready;
                if (!usePrepared)
                    foreach (Inca_District d in remaining)
                        if (d.Contains(p)) { usePrepared = true; break; }
                float goal = usePrepared ? prepared[z,x] : natural[z,x];
                if (current[z,x] == goal) continue;
                current[z,x] = goal;
                changed = true;
            }
            if (changed)
            {
                if (!t.runtime)
                {
                    t.runtime = Instantiate(t.natural);
                    t.runtime.name = t.natural.name + "_Playtest";
                    Assign(t, t.runtime);
                }
                t.runtime.SetHeights(r.x, r.y, current);
                t.terrain.Flush();
            }
        }

        if (ready) active.Add(district); else active.Remove(district);
        district.prepared = ready;
        TerrainUpdated?.Invoke();
        return true;
    }

    private void OnDestroy()
    {
        if (Instance != this) return;
        Instance = null;
        if (tiles == null) return;
        foreach (Tile t in tiles)
        {
            if (t == null) continue;
            if (t.terrain && t.original &&
                (t.terrain.terrainData == t.runtime || t.terrain.terrainData == t.natural))
                Assign(t, t.original);
            if (t.runtime) Destroy(t.runtime);
        }
        active.Clear();
    }
}

// Shared coordinates for the Editor sculptor and runtime heightmap composition.
public static class Inca_TerrainRegion
{
    public static Rect Bounds(List<Vector2> p)
    {
        if (p == null || p.Count == 0) return new Rect();
        float minX=p[0].x, maxX=minX, minZ=p[0].y, maxZ=minZ;
        foreach (Vector2 v in p)
        {
            minX=Mathf.Min(minX,v.x); maxX=Mathf.Max(maxX,v.x);
            minZ=Mathf.Min(minZ,v.y); maxZ=Mathf.Max(maxZ,v.y);
        }
        return Rect.MinMaxRect(minX,minZ,maxX,maxZ);
    }

    public static bool Touches(Rect a, Rect b)
    {
        return a.xMin <= b.xMax && a.xMax >= b.xMin &&
               a.yMin <= b.yMax && a.yMax >= b.yMin;
    }

    public static bool Intersects(Terrain t, Rect bounds)
    {
        Vector3 o=t.transform.position, s=t.terrainData.size;
        return Touches(new Rect(o.x,o.z,s.x,s.z),bounds);
    }

    public static RectInt SampleRect(Terrain t, Rect b)
    {
        if (!Intersects(t,b)) return new RectInt();
        Vector3 o=t.transform.position, s=t.terrainData.size;
        int n=t.terrainData.heightmapResolution-1;
        int x0=Mathf.Clamp(Mathf.FloorToInt((b.xMin-o.x)/s.x*n),0,n);
        int x1=Mathf.Clamp(Mathf.CeilToInt((b.xMax-o.x)/s.x*n),0,n);
        int z0=Mathf.Clamp(Mathf.FloorToInt((b.yMin-o.z)/s.z*n),0,n);
        int z1=Mathf.Clamp(Mathf.CeilToInt((b.yMax-o.z)/s.z*n),0,n);
        return new RectInt(x0,z0,x1-x0+1,z1-z0+1);
    }

    public static Vector2 WorldSample(Terrain t, int x, int z)
    {
        Vector3 o=t.transform.position, s=t.terrainData.size;
        int n=t.terrainData.heightmapResolution-1;
        return new Vector2(o.x+s.x*((float)x/n),o.z+s.z*((float)z/n));
    }

    public static bool TrySurface(Terrain[] terrains, Vector2 p, out Vector3 world)
    {
        world = new Vector3(p.x,0,p.y);
        foreach (Terrain t in terrains)
        {
            if (!t || !t.terrainData) continue;
            Vector3 o=t.transform.position, s=t.terrainData.size;
            if (p.x < o.x || p.x > o.x+s.x || p.y < o.z || p.y > o.z+s.z) continue;
            world.y=o.y+t.terrainData.GetInterpolatedHeight((p.x-o.x)/s.x,(p.y-o.z)/s.z);
            return true;
        }
        return false;
    }
}
