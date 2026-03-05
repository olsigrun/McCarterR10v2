using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities.Patent
{
    public class PatProductInv : BaseEntity
    {
        [Key]
        public int Id { get; set; }

        [Required]
        public int ProductId { get; set; }

        [Required]
        public int InvId { get; set; }

        public int OrderOfEntry { get; set; }

        public Invention? Invention { get; set; }
        public Product? Product { get; set; }
}
}
