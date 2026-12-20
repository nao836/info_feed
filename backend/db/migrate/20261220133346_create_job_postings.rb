class CreateJobPostings < ActiveRecord::Migration[8.1]
  def change
    create_table :job_postings do |t|
      t.references :entry, null: false, foreign_key: true, index: { unique: true }
      t.string :company_name, null: false

      t.timestamps
    end
  end
end
