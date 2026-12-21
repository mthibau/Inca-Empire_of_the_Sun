using System.Collections.Generic;
using UnityEngine;

public enum Inca_DistrictType
{
    Nature,
    Common,
    UrbanCenter,
    Monument
}

public enum Inca_Biome
{
    Chala,
    Yunga,
    Quechua,
    Suni,
    Puna,
    Janca,
    RupaRupa,
    Omagua
}

[DisallowMultipleComponent]
public class Inca_District : MonoBehaviour
{
    [Header("Identity")]
    public string districtID = "CUS_001";
    public string districtName = "District 001";

    [Header("Classification")]
    public Inca_DistrictType districtType;
    public Inca_Biome biome;

    [Header("Construction")]
    public bool prepared;

    [Header("Territorial Boundary")]
    public List<Vector2> vertices = new List<Vector2>();

    public bool Contains(Vector2 point)
    {
        return Contains(vertices, point);
    }

    public static bool Contains(List<Vector2> polygon, Vector2 p)
    {
        if (polygon == null || polygon.Count < 3) return false;
        bool inside = false;
        for (int i = 0, j = polygon.Count - 1; i < polygon.Count; j = i++)
        {
            Vector2 a = polygon[j], b = polygon[i];
            Vector2 edge = b - a;
            float lengthSquared = edge.sqrMagnitude;
            if (lengthSquared > 0f)
            {
                float t = Mathf.Clamp01(Vector2.Dot(p - a, edge) / lengthSquared);
                if ((p - (a + t * edge)).sqrMagnitude <= 0.000001f) return true;
            }
            if ((a.y > p.y) != (b.y > p.y) &&
                p.x < (double)a.x + ((double)b.x - a.x) * ((double)p.y - a.y) / ((double)b.y - a.y))
                inside = !inside;
        }
        return inside;
    }

    public static Vector3 GetTerrainPosition(Vector2 point)
    {
        foreach (Terrain terrain in Terrain.activeTerrains)
        {
            Vector3 origin = terrain.transform.position;
            Vector3 size = terrain.terrainData.size;

            if (point.x >= origin.x &&
                point.x <= origin.x + size.x &&
                point.y >= origin.z &&
                point.y <= origin.z + size.z)
            {
                Vector3 position =
                    new Vector3(point.x, 0, point.y);

                position.y =
                    terrain.SampleHeight(position)
                    + origin.y + 0.05f;

                return position;
            }
        }

        return new Vector3(point.x, 0, point.y);
    }

    public float GetAreaHectares()
    {
        double area = 0;

        for (int i = 0; i < vertices.Count; i++)
        {
            Vector2 a = vertices[i];
            Vector2 b = vertices[(i + 1) % vertices.Count];

            area += (double)a.x * b.y
                  - (double)b.x * a.y;
        }

        return (float)(System.Math.Abs(area) / 20000.0);
    }

    public Color GetDistrictColor()
    {
        switch (districtType)
        {
            case Inca_DistrictType.Nature:
                return Color.green;

            case Inca_DistrictType.Common:
                return Color.yellow;

            case Inca_DistrictType.UrbanCenter:
                return Color.cyan;

            case Inca_DistrictType.Monument:
                return new Color(1f, 0.65f, 0f);

            default:
                return Color.white;
        }
    }

    private void OnDrawGizmos()
    {
        if (vertices.Count < 2)
            return;

        Gizmos.color = GetDistrictColor();

        for (int i = 0; i < vertices.Count; i++)
        {
            Vector2 a = vertices[i];
            Vector2 b = vertices[(i + 1) % vertices.Count];

            int segments = Mathf.Clamp(
                Mathf.CeilToInt(Vector2.Distance(a, b) / 1f),
                1, 10000);

            for (int j = 0; j < segments; j++)
            {
                Vector2 start = Vector2.Lerp(
                    a, b, (float)j / segments);

                Vector2 end = Vector2.Lerp(
                    a, b, (float)(j + 1) / segments);

                Gizmos.DrawLine(
                    GetTerrainPosition(start),
                    GetTerrainPosition(end));
            }
        }
    }
}
