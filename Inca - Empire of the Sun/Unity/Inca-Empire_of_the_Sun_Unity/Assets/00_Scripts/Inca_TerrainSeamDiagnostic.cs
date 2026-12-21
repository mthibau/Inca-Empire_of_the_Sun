using UnityEngine;
using UnityEditor;
using System.Text;
using System.Linq;

public static class Inca_TerrainSeamDiagnostic
{
    [MenuItem("INCA/Terrain/Diagnose Seams")]
    public static void Diagnose()
    {
        var ts = Object.FindObjectsByType<Terrain>(FindObjectsSortMode.None)
            .Where(t => t.terrainData != null && t.name.StartsWith("Cusco_X")).ToArray();
        var log = new StringBuilder("INCA - Terrain Seam Diagnostic\n");
        log.AppendLine($"Terrains: {ts.Length} (expected 4)");
        foreach (var t in ts)
            log.AppendLine($"{t.name}: position={t.transform.position}, size={t.terrainData.size}, resolution={t.terrainData.heightmapResolution}, group={t.groupingID}, autoConnect={t.allowAutoConnect}");
        int pairs = 0;
        foreach (var a in ts)
        foreach (var b in ts)
        {
            if (a == b) continue;
            var p = a.transform.position; var q = b.transform.position;
            var s = a.terrainData.size; var r = b.terrainData.size;
            bool east = q.x > p.x && Mathf.Abs(q.z-p.z)<0.1f && Mathf.Abs(s.z-r.z)<0.1f;
            bool north = q.z > p.z && Mathf.Abs(q.x-p.x)<0.1f && Mathf.Abs(s.x-r.x)<0.1f;
            if (!east && !north) continue;
            pairs++;
            float gap = east ? q.x-p.x-s.x : q.z-p.z-s.z;
            int na = a.terrainData.heightmapResolution, nb = b.terrainData.heightmapResolution;
            int n = Mathf.Max(na,nb);
            double sum = 0; float max = 0; int worst = 0, over = 0;
            for(int i=0;i<n;i++)
            {
                float u = (float)i/(n-1);
                float ha = p.y + a.terrainData.GetInterpolatedHeight(east?1:u,east?u:1);
                float hb = q.y + b.terrainData.GetInterpolatedHeight(east?0:u,east?u:0);
                float d = Mathf.Abs(ha-hb); sum += d;
                if(d>max){max=d;worst=i;} if(d>0.01f)over++;
            }
            bool connected = east ? a.rightNeighbor==b && b.leftNeighbor==a : a.topNeighbor==b && b.bottomNeighbor==a;
            log.AppendLine($"\n{a.name} -> {b.name} ({(east?"X":"Z")})\nGap (+) / overlap (-): {gap:F6} m\nNeighbors linked: {connected}\nSamples: {n}, resolutions: {na}/{nb}\nMax height difference: {max:F6} m\nMean absolute difference: {sum/n:F6} m\nSamples above 1 cm: {over}/{n}\nWorst sample: {worst} (fraction {(float)worst/(n-1):F6})");
        }
        log.AppendLine($"\nPairs checked: {pairs} (expected 4). Read-only; no assets changed.");
        Debug.Log(log.ToString());
    }
}
