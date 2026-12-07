p = Person.find_by(id: 1)
if p
  p.encrypted_password = "$2a$10$FIdd7/4ZHDSN96SXZmjvkeGstLhxXwog13mBsGcvNrbzSkf0GXYN6"
  p.company_name = "Aargauer OL Verband"
  p.email = "root@aolv.ch"
  p.save!
end
