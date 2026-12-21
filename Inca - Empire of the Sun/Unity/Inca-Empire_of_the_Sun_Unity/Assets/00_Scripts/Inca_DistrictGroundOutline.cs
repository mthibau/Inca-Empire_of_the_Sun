using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

public static class Inca_DistrictGroundOutline
{
    // A world-space ribbon, not a camera-facing LineRenderer.
    public static void Build(Mesh mesh, List<Vector2> polygon, float width, float step, float offset)
    {
        mesh.Clear();
        if (polygon == null || polygon.Count < 3) return;
        var corners = new List<Vector2>();
        foreach (Vector2 p in polygon)
            if (corners.Count == 0 || (p-corners[corners.Count-1]).sqrMagnitude > .000001f)
                corners.Add(p);
        if (corners.Count > 1 && (corners[0]-corners[corners.Count-1]).sqrMagnitude <= .000001f)
            corners.RemoveAt(corners.Count-1);
        if (corners.Count < 3) return;

        Terrain[] terrains=Terrain.activeTerrains;
        if (terrains.Length==0) return;
        width=Mathf.Clamp(width,.1f,10f);
        step=Mathf.Clamp(step,.1f,2f);
        // Sample at least twice per heightmap cell, including across the width.
        foreach (Terrain t in terrains)
        {
            if (!t || !t.terrainData) continue;
            Vector3 scale=t.terrainData.heightmapScale;
            step=Mathf.Min(step,Mathf.Max(.05f,Mathf.Min(scale.x,scale.z)*.5f));
        }

        int n=corners.Count;
        var offsets=new Vector2[n];
        for (int i=0;i<n;i++)
        {
            Vector2 incoming=(corners[i]-corners[(i+n-1)%n]).normalized;
            Vector2 outgoing=(corners[(i+1)%n]-corners[i]).normalized;
            Vector2 a=new Vector2(-incoming.y,incoming.x);
            Vector2 b=new Vector2(-outgoing.y,outgoing.x);
            Vector2 m=(a+b).normalized;
            float dot=Vector2.Dot(m,b);
            offsets[i]=dot>.1f ? m*Mathf.Min(width*.5f/dot,width) : b*width*.5f;
        }

        var vertices=new List<Vector3>();
        var valid=new List<bool>();
        var indices=new List<int>();
        int across=Mathf.Clamp(Mathf.CeilToInt(width/step),1,32);
        int rowWidth=across+1;
        for(int i=0;i<n;i++)
        {
            int next=(i+1)%n;
            int count=Mathf.Max(1,Mathf.CeilToInt(Vector2.Distance(corners[i],corners[next])/step));
            for(int j=0;j<count;j++)
            {
                float f=(float)j/count;
                Vector2 center=Vector2.Lerp(corners[i],corners[next],f);
                Vector2 half=Vector2.Lerp(offsets[i],offsets[next],f);
                for(int k=0;k<=across;k++)
                {
                    Vector2 p=center+half*(2f*k/across-1f);
                    bool ok=Inca_TerrainRegion.TrySurface(terrains,p,out Vector3 v);
                    v.y+=Mathf.Clamp(offset,.005f,.2f);
                    vertices.Add(v); valid.Add(ok);
                }
            }
        }

        int rows=vertices.Count/rowWidth;
        for(int row=0;row<rows;row++)
        {
            int next=(row+1)%rows;
            for(int k=0;k<across;k++)
            {
                int a=row*rowWidth+k,b=a+1,c=next*rowWidth+k,d=c+1;
                if(valid[a]&&valid[b]&&valid[c]){indices.Add(a);indices.Add(c);indices.Add(b);}
                if(valid[b]&&valid[c]&&valid[d]){indices.Add(b);indices.Add(c);indices.Add(d);}
            }
        }
        mesh.indexFormat=IndexFormat.UInt32;
        mesh.SetVertices(vertices);
        mesh.SetTriangles(indices,0,true);
    }
}
