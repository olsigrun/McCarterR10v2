using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.DTOs
{
    public class FamilyTreeDiagramDTO
    {
        public string Text { get; set; }
        public string Client { get; set; }
        public string Title { get; set; }
        public string Type { get; set; } //F Family or TrademarkName, I Invention, C CountryApplication, T Trademark
        public int? Id { get; set; }
        public List<FamilyTreeDiagramDTO>? Children { get; set; }
    }
}
