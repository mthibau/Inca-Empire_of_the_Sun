using System.Collections.Generic;
using UnityEngine;

namespace Inca.Data
{
    public class GameDatabase : ScriptableObject
    {
        public List<ResourceDefinition> resources = new();
        public List<FaunaDefinition> fauna = new();
        public List<RecipeDefinition> recipes = new();

        Dictionary<string, ResourceDefinition> byId;

        public ResourceDefinition Get(string id)
        {
            if (byId == null)
            {
                byId = new Dictionary<string, ResourceDefinition>();
                foreach (var r in resources) byId[r.id] = r;
            }
            return byId.TryGetValue(id, out var found) ? found : null;
        }

        public void ClearCache() => byId = null;
    }
}
