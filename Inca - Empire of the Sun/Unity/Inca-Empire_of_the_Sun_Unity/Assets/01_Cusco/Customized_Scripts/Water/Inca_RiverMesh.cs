using UnityEngine;
using UnityEngine.Splines;
using Unity.Mathematics;
using System.Collections.Generic;
using UnityEngine.Rendering;

[ExecuteAlways]
[RequireComponent(typeof(MeshFilter))]
[RequireComponent(typeof(MeshRenderer))]
public class Inca_RiverMesh : MonoBehaviour
{
    [Header("Source")]
    public SplineContainer sourceSpline;

    [Header("River Geometry")]
    [Min(0.1f)]
    public float riverWidth = 200f;

    [Min(0.1f)]
    public float minimumRiverWidth = 2f;

    [Min(0.01f)]
    public float segmentsPerUnit = 0.5f;

    public float heightOffset = 0f;

    [Header("Automatic Bank Detection")]
    public bool adaptWidthToTerrain = true;

    [Min(0.1f)]
    public float bankSearchStep = 0.5f;

    public float bankHeightTolerance = 0.1f;

    [Min(0f)]
    public float bankOverlap = 0.5f;

    [Min(0f)]
    public float bankSmoothingDistance = 5f;

    [Header("Water Flow")]
    [Min(0.01f)]
    public float uvMetersPerTile = 10f;

    public bool reverseFlow = false;

    private Mesh riverMesh;
    private Terrain[] terrains;

    private bool TryGetTerrainHeight(
        Vector3 position,
        out float height)
    {
        foreach (Terrain terrain in terrains)
        {
            if (terrain == null ||
                terrain.terrainData == null)
                continue;

            Vector3 origin = terrain.transform.position;
            Vector3 size = terrain.terrainData.size;

            if (position.x >= origin.x &&
                position.x <= origin.x + size.x &&
                position.z >= origin.z &&
                position.z <= origin.z + size.z)
            {
                height = terrain.SampleHeight(position)
                         + origin.y;

                return true;
            }
        }

        height = 0f;
        return false;
    }

    private float FindBank(
        Vector3 center,
        Vector3 direction)
    {
        float maxDistance = riverWidth * 0.5f;

        float minDistance = Mathf.Min(
            minimumRiverWidth * 0.5f,
            maxDistance
        );

        if (!adaptWidthToTerrain)
            return maxDistance;

        float step = Mathf.Max(0.1f, bankSearchStep);

        if (!TryGetTerrainHeight(center, out float centerHeight))
            return minDistance;

        if (centerHeight > center.y + bankHeightTolerance)
            return minDistance;

        float previousDistance = 0f;

        for (float d = step;
             d <= maxDistance + step;
             d += step)
        {
            float currentDistance = Mathf.Min(d, maxDistance);

            Vector3 sample =
                center + direction * currentDistance;

            if (!TryGetTerrainHeight(
                sample,
                out float terrainHeight))
            {
                return Mathf.Clamp(
                    previousDistance,
                    minDistance,
                    maxDistance
                );
            }

            if (terrainHeight >
                center.y + bankHeightTolerance)
            {
                float low = previousDistance;
                float high = currentDistance;

                // Refine the shoreline intersection.
                for (int i = 0; i < 8; i++)
                {
                    float middle = (low + high) * 0.5f;

                    Vector3 test =
                        center + direction * middle;

                    if (TryGetTerrainHeight(
                        test,
                        out float testHeight) &&
                        testHeight <=
                        center.y + bankHeightTolerance)
                    {
                        low = middle;
                    }
                    else
                    {
                        high = middle;
                    }
                }

                return Mathf.Clamp(
                    low + bankOverlap,
                    minDistance,
                    maxDistance
                );
            }

            previousDistance = currentDistance;

            if (currentDistance >= maxDistance)
                break;
        }

        return maxDistance;
    }

    private float[] SmoothBanks(
        float[] widths,
        float[] distances)
    {
        float[] result = new float[widths.Length];

        if (bankSmoothingDistance <= 0f)
        {
            System.Array.Copy(
                widths,
                result,
                widths.Length
            );

            return result;
        }

        for (int i = 0; i < widths.Length; i++)
        {
            float total = widths[i];
            int count = 1;

            for (int j = i - 1; j >= 0; j--)
            {
                if (distances[i] - distances[j] >
                    bankSmoothingDistance)
                    break;

                total += widths[j];
                count++;
            }

            for (int j = i + 1;
                 j < widths.Length;
                 j++)
            {
                if (distances[j] - distances[i] >
                    bankSmoothingDistance)
                    break;

                total += widths[j];
                count++;
            }

            // Prevent smoothing from expanding
            // the river beyond detected banks.
            result[i] = Mathf.Min(
                widths[i],
                total / count
            );
        }

        return result;
    }

    [ContextMenu("Rebuild River Mesh")]
    public void RebuildRiverMesh()
    {
        if (sourceSpline == null)
        {
            Debug.LogWarning(
                "Assign a Spline Container."
            );

            return;
        }

        terrains = Terrain.activeTerrains;

        if (adaptWidthToTerrain &&
            terrains.Length == 0)
        {
            Debug.LogWarning(
                "No active Unity Terrains found."
            );

            return;
        }

        List<Vector3> vertices =
            new List<Vector3>();

        List<Vector2> uvs =
            new List<Vector2>();

        List<int> triangles =
            new List<int>();

        List<Color> colors =
            new List<Color>();

        for (int s = 0;
             s < sourceSpline.Splines.Count;
             s++)
        {
            float length =
                sourceSpline.CalculateLength(s);

            if (length <= 0.001f)
                continue;

            int segments = Mathf.Max(
                2,
                Mathf.CeilToInt(
                    length * segmentsPerUnit
                )
            );

            int pointCount = segments + 1;

            Vector3[] positions =
                new Vector3[pointCount];

            Vector3[] directions =
                new Vector3[pointCount];

            float[] distances =
                new float[pointCount];

            float[] leftWidths =
                new float[pointCount];

            float[] rightWidths =
                new float[pointCount];

            float distance = 0f;

            Vector3 previousPosition =
                Vector3.zero;

            Vector3 previousForward =
                Vector3.forward;

            // STEP 1: Sample spline and detect banks.

            for (int i = 0; i < pointCount; i++)
            {
                float t = (float)i / segments;

                sourceSpline.Evaluate(
                    s,
                    t,
                    out float3 splinePosition,
                    out float3 splineTangent,
                    out float3 splineUp
                );

                Vector3 position =
                    (Vector3)splinePosition;

                Vector3 forward =
                    (Vector3)splineTangent;

                forward.y = 0f;

                if (forward.sqrMagnitude <
                    0.000001f)
                {
                    forward = previousForward;
                }

                forward.Normalize();

                previousForward = forward;

                Vector3 right = Vector3.Cross(
                    Vector3.up,
                    forward
                ).normalized;

                position.y += heightOffset;

                if (i > 0)
                {
                    distance += Vector3.Distance(
                        previousPosition,
                        position
                    );
                }

                previousPosition = position;

                positions[i] = position;
                directions[i] = right;
                distances[i] = distance;

                leftWidths[i] = FindBank(
                    position,
                    -right
                );

                rightWidths[i] = FindBank(
                    position,
                    right
                );
            }

            // STEP 2: Smooth detected banks.

            leftWidths = SmoothBanks(
                leftWidths,
                distances
            );

            rightWidths = SmoothBanks(
                rightWidths,
                distances
            );

            // STEP 3: Generate the river mesh.

            int startIndex = vertices.Count;

            for (int i = 0; i < pointCount; i++)
            {
                Vector3 position = positions[i];
                Vector3 right = directions[i];

                Vector3 leftVertex =
                    position - right * leftWidths[i];

                Vector3 rightVertex =
                    position + right * rightWidths[i];

                vertices.Add(
                    transform.InverseTransformPoint(
                        leftVertex
                    )
                );

                vertices.Add(
                    transform.InverseTransformPoint(
                        rightVertex
                    )
                );

                float v =
                    distances[i] / uvMetersPerTile;

                if (reverseFlow)
                    v = -v;

                uvs.Add(new Vector2(0f, v));
                uvs.Add(new Vector2(1f, v));

                colors.Add(Color.white);
                colors.Add(Color.white);

                if (i < segments)
                {
                    int index = startIndex + i * 2;

                    triangles.Add(index);
                    triangles.Add(index + 2);
                    triangles.Add(index + 1);

                    triangles.Add(index + 1);
                    triangles.Add(index + 2);
                    triangles.Add(index + 3);
                }
            }
        }

        // STEP 4: Build final mesh.

        if (riverMesh == null)
        {
            riverMesh = new Mesh();

            riverMesh.name =
                "INCA Generated River Mesh V2";
        }

        riverMesh.Clear();

        riverMesh.indexFormat =
            IndexFormat.UInt32;

        riverMesh.SetVertices(vertices);
        riverMesh.SetUVs(0, uvs);
        riverMesh.SetColors(colors);
        riverMesh.SetTriangles(triangles, 0);

        riverMesh.RecalculateNormals();
        riverMesh.RecalculateTangents();
        riverMesh.RecalculateBounds();

        GetComponent<MeshFilter>().sharedMesh =
            riverMesh;

        Debug.Log(
            "INCA River Mesh V2 generated. " +
            "Vertices: " + vertices.Count +
            " | Terrains detected: " +
            terrains.Length
        );
    }
}
