using R10.Core.Entities;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.Shared.ViewModels
{
    public class ProductViewModel : BaseEntity
    {
        public int Id { get; set; }
        public int ParentId { get; set; }
        public int ProductId { get; set; }

        [Display(Name = "Product")]
        public string? ProductName { get; set; }
    }

    
}
