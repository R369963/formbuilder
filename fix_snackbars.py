import os
import re

lib_dir = '/Users/moneetha/.gemini/antigravity/scratch/form_builder_admin/lib'

import_statement = "import 'package:form_builder_admin/utils/app_snackbar.dart';\n"

for root, _, files in os.walk(lib_dir):
    for file in files:
        if file.endswith('.dart'):
            filepath = os.path.join(root, file)
            with open(filepath, 'r') as f:
                content = f.read()
            
            if 'Get.snackbar(' in content:
                # Replace Get.snackbar( with AppSnackbar.show(
                new_content = content.replace('Get.snackbar(', 'AppSnackbar.show(')
                
                # Add import if not present
                if import_statement.strip() not in new_content:
                    # Find the last import
                    lines = new_content.split('\n')
                    last_import_idx = -1
                    for i, line in enumerate(lines):
                        if line.startswith('import '):
                            last_import_idx = i
                    
                    if last_import_idx != -1:
                        lines.insert(last_import_idx + 1, import_statement.strip())
                    else:
                        lines.insert(0, import_statement.strip())
                    
                    new_content = '\n'.join(lines)
                
                with open(filepath, 'w') as f:
                    f.write(new_content)
                print(f"Fixed {filepath}")
