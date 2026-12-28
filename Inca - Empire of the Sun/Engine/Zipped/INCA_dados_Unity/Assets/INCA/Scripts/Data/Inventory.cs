using System.Collections.Generic;

namespace Inca.Data
{
    // Estado em tempo de jogo, separado das definições.
    public class Inventory
    {
        readonly Dictionary<string, int> stock = new();

        public int Count(ResourceDefinition r) => stock.TryGetValue(r.id, out var n) ? n : 0;

        public void Add(ResourceDefinition r, int amount) => stock[r.id] = Count(r) + amount;

        // Consome os insumos só se todos estiverem disponíveis.
        public bool TryCraft(RecipeDefinition recipe, bool hasWater)
        {
            if (recipe.requiresWater && !hasWater) return false;

            var use = new Dictionary<string, int>();
            foreach (var ing in recipe.inputs)
            {
                var pick = ing.options.Find(o =>
                    Count(o) - (use.TryGetValue(o.id, out var u) ? u : 0) >= ing.amount);
                if (pick == null) return false;
                use[pick.id] = (use.TryGetValue(pick.id, out var prev) ? prev : 0) + ing.amount;
            }

            foreach (var kv in use) stock[kv.Key] -= kv.Value;
            Add(recipe.output, recipe.outputAmount);
            return true;
        }
    }
}
