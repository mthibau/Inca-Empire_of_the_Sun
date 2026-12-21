using UnityEngine;

[RequireComponent(typeof(Inca_District))]
public class Inca_DistrictPreparation : MonoBehaviour
{
    public GameObject naturalEnvironment;
    public GameObject preparedEnvironment;

    private bool IsSafeRoot(GameObject root)
    {
        return root && root != gameObject && !transform.IsChildOf(root.transform);
    }

    public void Apply(bool ready)
    {
        if (IsSafeRoot(naturalEnvironment)) naturalEnvironment.SetActive(!ready);
        if (IsSafeRoot(preparedEnvironment)) preparedEnvironment.SetActive(ready);
    }

    void Start() { Apply(GetComponent<Inca_District>().prepared); }

    public bool TrySetPrepared(bool ready, out string error)
    {
        return TrySetDistrict(GetComponent<Inca_District>(), ready, out error);
    }

    public static bool TrySetDistrict(Inca_District district, bool ready, out string error)
    {
        var controller = Inca_TerrainStateController.Instance;
        if (!controller)
        {
            error = "Configure Playtest Terrain States in Sculptor V3.";
            return false;
        }
        if (!controller.TrySetDistrictPrepared(district, ready, out error)) return false;
        var prep = district.GetComponent<Inca_DistrictPreparation>();
        if (prep) prep.Apply(ready);
        return true;
    }

    public void Prepare()
    {
        if (!TrySetPrepared(true, out string error)) Debug.LogError("INCA: " + error, this);
    }
}
