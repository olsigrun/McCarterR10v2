using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Core.Entities.DMS
{
    public class DMSValuationMatrixRate : BaseEntity, IValidatableObject
    {
        [Key]
        public int RateId { get; set; }

        public int ValId { get; set; }

        [Display(Name = "In Use?")]
        public bool InUse { get; set; }

        [Required, StringLength(255)]
        public string Rating { get; set; }

        [Display(Name = "Min Value")]
        [StringLength(1)]
        public string? WeightMin { get; set; }

        [Display(Name = "Max Value")]
        [StringLength(1)]
        public string? WeightMax { get; set; }

        public int OrderOfEntry { get; set; }

        [NotMapped]
        public byte[]? ParentTStamp { get; set; }

        [NotMapped]
        public string? RatingSystem { get; set; }

        [NotMapped]
        public bool CanEditWeight { get; set; }

        [NotMapped]
        public bool CanDelete { get; set; }

        public DMSValuationMatrix? DMSValuationMatrix { get; set; }

        public List<DMSValuation>? Valuations { get; set; }

        IEnumerable<ValidationResult> IValidatableObject.Validate(ValidationContext validationContext)
        {
            List<ValidationResult> res = new List<ValidationResult>();
            string ratingSystem;

            if (string.IsNullOrEmpty(RatingSystem)) ratingSystem = "NULL";
            else ratingSystem = RatingSystem.ToUpper();

            if (ratingSystem == "NUMERIC RANGE")
            {
                if (string.IsNullOrEmpty(WeightMin))
                {
                    ValidationResult mss = new ValidationResult("Min Value cannot be null.");
                    res.Add(mss);

                    return res;
                }

                if (string.IsNullOrEmpty(WeightMax))
                {
                    ValidationResult mss = new ValidationResult("Max Value cannot be null.");
                    res.Add(mss);

                    return res;
                }

                char minCharVal, maxCharVal;
                bool isMinChar = char.TryParse(WeightMin.ToUpper(), out minCharVal);
                bool isMaxChar = char.TryParse(WeightMax.ToUpper(), out maxCharVal);

                int minVal = 0, maxVal = 0;
                bool isMinInt = int.TryParse(minCharVal.ToString(), out minVal);
                bool isMaxInt = int.TryParse(maxCharVal.ToString(), out maxVal);

                bool isMinLet = char.IsLetter(minCharVal);
                bool isMaxLet = char.IsLetter(maxCharVal);

                //Check if same type of int or letter
                if ((isMinInt != isMaxInt) || (isMinLet != isMaxLet))
                {
                    ValidationResult mss = new ValidationResult("Min Value and Max Value must be of the same type.");
                    res.Add(mss);
                }

                if (isMinChar && isMaxChar && ((isMinInt && isMaxInt) || (isMinLet && isMaxLet)))
                {
                    //Both char are same type of int or letter, check for range
                    if (minCharVal >= maxCharVal)
                    {
                        ValidationResult mss = new ValidationResult("Min Value must be less than Max Value.");
                        res.Add(mss);
                    }
                }

                if (!string.IsNullOrEmpty(WeightMin))
                {
                    if (!isMinInt && !isMinLet)
                    {
                        ValidationResult mss = new ValidationResult("Min Value must be an integer or a letter.");
                        res.Add(mss);
                    }
                }

                if (!string.IsNullOrEmpty(WeightMax))
                {
                    if (!isMaxInt && !isMaxLet)
                    {
                        ValidationResult mss = new ValidationResult("Max Value must be an integer or a letter.");
                        res.Add(mss);
                    }
                }
            }
            else if (ratingSystem != "NUMERIC RANGE" && ratingSystem != "NULL")
            {
                if (string.IsNullOrEmpty(WeightMin))
                {
                    ValidationResult mss = new ValidationResult("Value cannot be null.");
                    res.Add(mss);

                    return res;
                }

                if (ratingSystem == "NUMERIC")
                {
                    char minCharVal;
                    bool isMinChar = char.TryParse(WeightMin.ToUpper(), out minCharVal);

                    int minVal = 0;
                    bool isMinInt = int.TryParse(minCharVal.ToString(), out minVal);

                    if (!isMinInt)
                    {
                        ValidationResult mss = new ValidationResult("Value must be an integer.");
                        res.Add(mss);
                    }
                }
                else if (ratingSystem == "LETTERS")
                {
                    char minCharVal;
                    bool isMinChar = char.TryParse(WeightMin.ToUpper(), out minCharVal);

                    bool isMinLet = char.IsLetter(minCharVal);

                    if (!isMinLet)
                    {
                        ValidationResult mss = new ValidationResult("Value must be a letter.");
                        res.Add(mss);
                    }
                }
            }            

            return res;
        }
    }
}
