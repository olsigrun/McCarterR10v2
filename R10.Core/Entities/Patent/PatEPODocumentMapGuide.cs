using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities.Patent
{
    public class PatEPODocumentMapGuide : BaseEntity
    {
        [Key]
        public int GuideId { get; set; }

        [Required]
        public int MapId { get; set; }
                
        [Required, Display(Name = "File Name")]
        public string? GuideFileName { get; set; }
        
        [Required, Display(Name = "Order Of Entry")]
        public int OrderOfEntry { get; set; }


        public PatEPODocumentMap? Map { get; set; }
    }
}
