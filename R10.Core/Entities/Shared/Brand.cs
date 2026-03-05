using System;
using System.Collections.Generic;
using System.Text;
using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities
{
    public class Brand : BaseEntity
    {
        public int BrandId { get; set; }

        [Key]
        [Required]
        [StringLength(25)]
        [Display(Name = "Brand")]
        public string?  BrandName { get; set; }

        public string?  BrandType { get; set; }

        public string?  Remarks { get; set; }
    }

}
